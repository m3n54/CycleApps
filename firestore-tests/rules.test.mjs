import { after, before, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  arrayRemove,
  arrayUnion,
  deleteDoc,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-siklus',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

after(async () => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'profiles/p1'), {
      ownerUid: 'alice',
      memberUids: ['alice'],
      name: 'Alice',
      defaultCycleLength: 28,
      defaultPeriodLength: 5,
    });
    await setDoc(doc(db, 'invites/ABC234'), {
      profileId: 'p1',
      createdBy: 'alice',
      expiresAt: Timestamp.fromMillis(Date.now() + 3_600_000),
      usedBy: null,
    });
    await setDoc(doc(db, 'invites/EXP234'), {
      profileId: 'p1',
      createdBy: 'alice',
      expiresAt: Timestamp.fromMillis(Date.now() - 1_000),
      usedBy: null,
    });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();

const day = (uid, extra = {}) => ({
  date: '2026-10-15',
  flow: 'medium',
  symptoms: [],
  moods: [],
  energy: null,
  cervicalMucus: 'creamy',
  sexualActivity: 'protected',
  note: '',
  updatedBy: uid,
  updatedAt: serverTimestamp(),
  ...extra,
});

const interaction = (senderUid, extra = {}) => ({
  senderUid,
  senderName: senderUid,
  emoji: '🧋',
  text: 'Boba hangat!',
  customNote: null,
  replyEmoji: null,
  replyText: null,
  repliedAt: null,
  createdAt: new Date().toISOString(),
  isRead: false,
  ...extra,
});

const joinWithBatch = (db, uid, profileId, code, memberToAdd = uid) => {
  const batch = writeBatch(db);
  batch.update(doc(db, `profiles/${profileId}`), {
    memberUids: arrayUnion(memberToAdd),
    joinedWithCode: code,
  });
  batch.update(doc(db, `invites/${code}`), {
    usedBy: uid,
  });
  return batch.commit();
};

test('user can only access their own user doc', async () => {
  await assertSucceeds(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: 'p1' }));
  await assertFails(getDoc(doc(as('bob'), 'users/alice')));
});

test('stranger cannot read profile or days', async () => {
  await assertFails(getDoc(doc(as('bob'), 'profiles/p1')));
  await assertFails(getDoc(doc(as('bob'), 'profiles/p1/days/2026-10-15')));
});

test('owner can write a valid day', async () => {
  await assertSucceeds(setDoc(doc(as('alice'), 'profiles/p1/days/2026-10-15'), day('alice')));
});

test('day must carry the writer uid, matching date, valid key and allowed keys', async () => {
  const db = as('alice');
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('bob')));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-16'), day('alice')));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-1-5'), day('alice', { date: '2026-1-5' })));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice', { hacked: true })));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice', { note: 'x'.repeat(2001) })));
});

test('stranger cannot write days', async () => {
  await assertFails(setDoc(doc(as('bob'), 'profiles/p1/days/2026-10-15'), day('bob')));
});

test('user can create a profile only as its sole member', async () => {
  const db = as('bob');
  await assertSucceeds(setDoc(doc(db, 'profiles/p2'), {
    ownerUid: 'bob',
    memberUids: ['bob'],
    name: 'Bob',
    defaultCycleLength: 28,
    defaultPeriodLength: 5,
  }));
  await assertFails(setDoc(doc(db, 'profiles/p3'), {
    ownerUid: 'bob',
    memberUids: ['bob', 'alice'],
    name: 'X',
    defaultCycleLength: 28,
    defaultPeriodLength: 5,
  }));
  await assertFails(setDoc(doc(db, 'profiles/p4'), {
    ownerUid: 'bob',
    memberUids: ['bob'],
    name: 'Bob',
    defaultCycleLength: 99,
    defaultPeriodLength: 5,
  }));
});

test('valid invite lets bob join atomically and read profile and days', async () => {
  const db = as('bob');
  await assertSucceeds(getDoc(doc(db, 'invites/ABC234')));
  // Non-atomic join without marking invite usedBy fails
  await assertFails(updateDoc(doc(db, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABC234',
  }));
  await assertSucceeds(joinWithBatch(db, 'bob', 'p1', 'ABC234'));
  await assertSucceeds(getDoc(doc(db, 'profiles/p1')));
});

test('expired or missing invite cannot be used', async () => {
  const db = as('bob');
  await assertFails(joinWithBatch(db, 'bob', 'p1', 'EXP234'));
  await assertFails(joinWithBatch(db, 'bob', 'p1', 'NAB234'));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { memberUids: arrayUnion('bob') }));
});

test('invite cannot be used to add someone else', async () => {
  await assertFails(joinWithBatch(as('bob'), 'bob', 'p1', 'ABC234', 'charlie'));
});

test('only owner can create valid invites for a profile and TTL is capped at 25h', async () => {
  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  const clockSkew24h = Timestamp.fromMillis(Date.now() + 24 * 3_600_000 + 300_000);
  const overLimit25h = Timestamp.fromMillis(Date.now() + 26 * 3_600_000);
  await assertSucceeds(setDoc(doc(as('alice'), 'invites/NEW234'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));
  await assertSucceeds(setDoc(doc(as('alice'), 'invites/SKW234'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: clockSkew24h,
    usedBy: null,
  }));
  await assertFails(setDoc(doc(as('alice'), 'invites/XVR234'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: overLimit25h,
    usedBy: null,
  }));
  await assertFails(setDoc(doc(as('alice'), 'invites/NEW235'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
  }));
  await assertFails(setDoc(doc(as('bob'), 'invites/BAD234'), {
    profileId: 'p1',
    createdBy: 'bob',
    expiresAt: future,
    usedBy: null,
  }));
});

test('replay of consumed invite fails', async () => {
  await assertSucceeds(joinWithBatch(as('bob'), 'bob', 'p1', 'ABC234'));
  // Evict bob so memberUids is size 1 again, proving replay is blocked by usedBy
  await assertSucceeds(updateDoc(doc(as('alice'), 'profiles/p1'), {
    memberUids: arrayRemove('bob'),
  }));
  await assertFails(joinWithBatch(as('charlie'), 'charlie', 'p1', 'ABC234'));
});

test('3rd user cannot join when memberUids.size() == 2', async () => {
  await assertSucceeds(joinWithBatch(as('bob'), 'bob', 'p1', 'ABC234'));
  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  await assertSucceeds(setDoc(doc(as('alice'), 'invites/NEW234'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));
  await assertFails(joinWithBatch(as('charlie'), 'charlie', 'p1', 'NEW234'));
});

test('non-owner cannot create invite or write days', async () => {
  await assertSucceeds(joinWithBatch(as('bob'), 'bob', 'p1', 'ABC234'));
  await assertSucceeds(setDoc(doc(as('alice'), 'profiles/p1/days/2026-10-15'), day('alice')));

  const bobDb = as('bob');
  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  await assertFails(setDoc(doc(bobDb, 'invites/PRT234'), {
    profileId: 'p1',
    createdBy: 'bob',
    expiresAt: future,
    usedBy: null,
  }));
  await assertFails(setDoc(doc(bobDb, 'profiles/p1/days/2026-10-16'), day('bob', { date: '2026-10-16' })));
  await assertFails(deleteDoc(doc(bobDb, 'profiles/p1/days/2026-10-15')));
  await assertSucceeds(getDoc(doc(bobDb, 'profiles/p1/days/2026-10-15')));

  // Partner cannot change owner-only profile settings, but can update partnerName and selectedMascot
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { defaultCycleLength: 30 }));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { name: 'Hacked' }));
  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1'), { partnerName: 'Bob' }));
  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1'), { selectedMascot: 'babyDino' }));
});

test('owner can evict partner and partner can self-leave', async () => {
  await assertSucceeds(joinWithBatch(as('bob'), 'bob', 'p1', 'ABC234'));
  await assertSucceeds(updateDoc(doc(as('alice'), 'profiles/p1'), {
    memberUids: arrayRemove('bob'),
  }));
  await assertFails(updateDoc(doc(as('alice'), 'profiles/p1'), {
    memberUids: arrayRemove('alice'),
  }));

  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  await assertSucceeds(setDoc(doc(as('alice'), 'invites/REJ234'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));
  await assertSucceeds(joinWithBatch(as('charlie'), 'charlie', 'p1', 'REJ234'));
  await assertFails(updateDoc(doc(as('charlie'), 'profiles/p1'), {
    memberUids: arrayRemove('alice'),
  }));
  await assertSucceeds(updateDoc(doc(as('charlie'), 'profiles/p1'), {
    memberUids: arrayRemove('charlie'),
  }));
});

test('member cannot spoof senderUid on interactions', async () => {
  await assertSucceeds(joinWithBatch(as('bob'), 'bob', 'p1', 'ABC234'));

  const bobDb = as('bob');
  const aliceDb = as('alice');
  await assertFails(setDoc(doc(bobDb, 'profiles/p1/interactions/i1'), interaction('alice')));
  await assertFails(setDoc(doc(bobDb, 'profiles/p1/interactions/i1'), interaction('bob', { isRead: true })));
  await assertFails(setDoc(doc(bobDb, 'profiles/p1/interactions/i1'), interaction('bob', { replyEmoji: '💖' })));
  await assertSucceeds(setDoc(doc(bobDb, 'profiles/p1/interactions/i1'), interaction('bob')));

  // Sender cannot mark/reply own interaction; partner can
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1/interactions/i1'), { isRead: true }));
  await assertSucceeds(updateDoc(doc(aliceDb, 'profiles/p1/interactions/i1'), {
    replyEmoji: '💖',
    replyText: 'Makasih yaa',
    repliedAt: new Date().toISOString(),
    isRead: true,
  }));

  // Only sender can delete their own interaction
  await assertFails(deleteDoc(doc(aliceDb, 'profiles/p1/interactions/i1')));
  await assertSucceeds(deleteDoc(doc(bobDb, 'profiles/p1/interactions/i1')));
});
