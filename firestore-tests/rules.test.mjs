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
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-siklus',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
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
      activeInviteCode: 'ABCD2345',
    });
    await setDoc(doc(db, 'invites/ABCD2345'), {
      profileId: 'p1',
      createdBy: 'alice',
      expiresAt: Timestamp.fromMillis(Date.now() + 3_600_000),
      usedBy: null,
    });
    await setDoc(doc(db, 'invites/OLDC2345'), {
      profileId: 'p1',
      createdBy: 'alice',
      expiresAt: Timestamp.fromMillis(Date.now() - 1_000),
      usedBy: null,
    });
    await setDoc(doc(db, 'invites/USED2345'), {
      profileId: 'p1',
      createdBy: 'alice',
      expiresAt: Timestamp.fromMillis(Date.now() + 3_600_000),
      usedBy: 'charlie',
    });
    await setDoc(doc(db, 'app_config/version'), {
      versionCode: 9,
      versionName: '1.1.1',
    });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

const day = (uid, extra = {}) => ({
  date: '2026-10-15',
  flow: 'medium',
  symptoms: [],
  moods: [],
  energy: null,
  cervicalMucus: 'creamy',
  sexualActivity: 'protected',
  selfCareCompleted: ['menstrual_warm_drink'],
  note: '',
  updatedBy: uid,
  updatedAt: serverTimestamp(),
  ...extra,
});

const interaction = (uid, extra = {}) => ({
  senderUid: uid,
  senderName: 'Alice',
  emoji: '🧸',
  text: 'Peluk hangat',
  customNote: null,
  replyEmoji: null,
  replyText: null,
  repliedAt: null,
  createdAt: serverTimestamp(),
  isRead: false,
  ...extra,
});

async function joinBob() {
  const bobDb = as('bob');
  const batch = writeBatch(bobDb);
  batch.update(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
    activeInviteCode: null,
  });
  batch.update(doc(bobDb, 'invites/ABCD2345'), { usedBy: 'bob' });
  await assertSucceeds(batch.commit());
  return bobDb;
}

test('unauthenticated requests are denied on private data and allowed on app_config read', async () => {
  await assertFails(getDoc(doc(anon(), 'users/alice')));
  await assertFails(getDoc(doc(anon(), 'profiles/p1')));
  await assertFails(getDoc(doc(anon(), 'invites/ABCD2345')));
  await assertSucceeds(getDoc(doc(anon(), 'app_config/version')));
  await assertFails(setDoc(doc(anon(), 'app_config/version'), { versionCode: 99 }));
});

test('user can create, update, clear, and delete their own user doc with valid schema', async () => {
  await assertSucceeds(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: 'p1' }));
  await assertSucceeds(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: null }));
  await assertFails(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: 123 }));
  await assertFails(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: 'x'.repeat(129) }));
  await assertFails(setDoc(doc(as('alice'), 'users/alice'), { hacked: true }));
  await assertFails(getDoc(doc(as('bob'), 'users/alice')));
  await assertSucceeds(deleteDoc(doc(as('alice'), 'users/alice')));
});

test('stranger cannot read or list profiles, days, or invites', async () => {
  await assertFails(getDoc(doc(as('bob'), 'profiles/p1')));
  await assertFails(getDocs(collection(as('bob'), 'profiles')));
  await assertFails(getDocs(collection(as('bob'), 'invites')));
  await assertFails(getDoc(doc(as('bob'), 'profiles/p1/days/2026-10-15')));
});

test('owner can write/delete valid days while partner is strictly read-only on days/*', async () => {
  const aliceDb = as('alice');
  await assertSucceeds(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15'), day('alice')));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/invalid'), day('alice', { date: 'invalid' })));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15'), day('bob')));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-16'), day('alice')));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15'), day('alice', { hacked: true })));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15'), day('alice', { note: 'x'.repeat(2001) })));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15'), day('alice', { flow: 'unknown' })));
  await assertFails(setDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15'), day('alice', { selfCareCompleted: ['arbitrary_unbounded_payload'] })));

  const bobDb = await joinBob();
  // Partner can read owner's days
  await assertSucceeds(getDoc(doc(bobDb, 'profiles/p1/days/2026-10-15')));
  // Partner CANNOT create, overwrite, or delete owner's health records
  await assertFails(setDoc(doc(bobDb, 'profiles/p1/days/2026-10-16'), day('bob', { date: '2026-10-16' })));
  await assertFails(setDoc(doc(bobDb, 'profiles/p1/days/2026-10-15'), day('bob')));
  await assertFails(deleteDoc(doc(bobDb, 'profiles/p1/days/2026-10-15')));
  // Owner can delete their own day
  await assertSucceeds(deleteDoc(doc(aliceDb, 'profiles/p1/days/2026-10-15')));
});

test('partner RBAC blocks mutating owner cycle settings, owner name, activeSignal, or ownerUid', async () => {
  const bobDb = await joinBob();
  // Allowed partner updates
  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1'), {
    partnerName: 'Bobi',
    signalReaction: 'hugSent',
  }));
  // Disallowed owner-only mutations
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { defaultCycleLength: 15 }));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { defaultPeriodLength: 15 }));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { name: 'Hacked' }));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { activeSignal: 'needHug', signalUpdatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { ownerUid: 'bob' }));
  // Invalid signal/reaction enums rejected even for owner
  await assertFails(updateDoc(doc(as('alice'), 'profiles/p1'), { activeSignal: 'notARealSignal' }));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { signalReaction: 'notARealReaction' }));
});

test('dead lastInteraction field cannot be written by profile members', async () => {
  await assertFails(updateDoc(doc(as('alice'), 'profiles/p1'), {
    lastInteraction: { payload: 'x'.repeat(500) },
  }));
});

test('user can create a profile only as its sole member', async () => {
  const db = as('bob');
  await assertSucceeds(setDoc(doc(db, 'profiles/p2'), {
    ownerUid: 'bob',
    memberUids: ['bob'],
    name: 'Bob',
    defaultCycleLength: 28,
    defaultPeriodLength: 5,
    createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(db, 'profiles/p3'), {
    ownerUid: 'bob',
    memberUids: ['bob', 'alice'],
    name: 'X',
    defaultCycleLength: 28,
    defaultPeriodLength: 5,
  }));
});

test('valid single-use invite enforces atomic batch, activeInviteCode revocation, and 2-member cap', async () => {
  const bobDb = as('bob');
  await assertSucceeds(getDoc(doc(bobDb, 'invites/ABCD2345')));
  // Non-atomic profile update without consuming invite MUST fail
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
    activeInviteCode: null,
  }));
  // Existing member (alice) cannot burn an unused invite without joining
  await assertFails(updateDoc(doc(as('alice'), 'invites/ABCD2345'), { usedBy: 'alice' }));

  // Atomic batch consuming invite succeeds
  await joinBob();

  // Owner cannot create a new invite while already paired (2-member cap)
  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  await assertFails(setDoc(doc(as('alice'), 'invites/PAIR2345'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));

  // Even if a second valid unused invite existed, a 3rd user cannot exceed 2-member cap
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'invites/THRD2345'), {
      profileId: 'p1',
      createdBy: 'alice',
      expiresAt: future,
      usedBy: null,
    });
    await updateDoc(doc(db, 'profiles/p1'), { activeInviteCode: 'THRD2345' });
  });
  const charlieDb = as('charlie');
  const charlieBatch = writeBatch(charlieDb);
  charlieBatch.update(doc(charlieDb, 'profiles/p1'), {
    memberUids: arrayUnion('charlie'),
    joinedWithCode: 'THRD2345',
    activeInviteCode: null,
  });
  charlieBatch.update(doc(charlieDb, 'invites/THRD2345'), { usedBy: 'charlie' });
  await assertFails(charlieBatch.commit());
});

test('revoked activeInviteCode cannot be used to join after replacement or partner removal', async () => {
  await updateDoc(doc(as('alice'), 'profiles/p1'), { activeInviteCode: null });
  const bobDb = as('bob');
  const batch = writeBatch(bobDb);
  batch.update(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
    activeInviteCode: null,
  });
  batch.update(doc(bobDb, 'invites/ABCD2345'), { usedBy: 'bob' });
  await assertFails(batch.commit());
});

test('expired, used, or missing invite cannot be read or used', async () => {
  const db = as('bob');
  await assertFails(getDoc(doc(db, 'invites/OLDC2345')));
  await assertFails(getDoc(doc(db, 'invites/USED2345')));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { memberUids: arrayUnion('bob'), joinedWithCode: 'OLDC2345' }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { memberUids: arrayUnion('bob'), joinedWithCode: 'USED2345' }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { memberUids: arrayUnion('bob'), joinedWithCode: 'NOPE2345' }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { memberUids: arrayUnion('bob') }));
});

test('invite cannot be used to add someone else or pad duplicate UIDs', async () => {
  await assertFails(updateDoc(doc(as('bob'), 'profiles/p1'), {
    memberUids: arrayUnion('charlie'),
    joinedWithCode: 'ABCD2345',
  }));
  await assertFails(updateDoc(doc(as('bob'), 'profiles/p1'), {
    memberUids: ['alice', 'alice', 'bob'],
    joinedWithCode: 'ABCD2345',
  }));
});

test('only profile owner can create valid 8+ char invites within 24h TTL', async () => {
  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  const farFuture = Timestamp.fromMillis(Date.now() + 48 * 3_600_000);
  await assertSucceeds(setDoc(doc(as('alice'), 'invites/NEWC2345'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));
  await assertFails(setDoc(doc(as('alice'), 'invites/SHORT'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));
  await assertFails(setDoc(doc(as('alice'), 'invites/LONG2345'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: farFuture,
    usedBy: null,
  }));
  await assertFails(setDoc(doc(as('bob'), 'invites/BADC2345'), {
    profileId: 'p1',
    createdBy: 'bob',
    expiresAt: future,
    usedBy: null,
  }));
});

test('owner can remove partner (clearing activeInviteCode), partner can leave, and owner can delete profile', async () => {
  const bobDb = await joinBob();
  // Partner cannot delete profile or kick owner
  await assertFails(deleteDoc(doc(bobDb, 'profiles/p1')));
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), { memberUids: ['bob'] }));

  // Owner removes partner explicitly (tests isOwnerRemovingPartner!)
  await assertSucceeds(updateDoc(doc(as('alice'), 'profiles/p1'), {
    memberUids: ['alice'],
    activeInviteCode: null,
  }));

  // Re-invite bob, then test partner leaving (isPartnerLeaving)
  const future = Timestamp.fromMillis(Date.now() + 3_600_000);
  await assertSucceeds(setDoc(doc(as('alice'), 'invites/REJN2345'), {
    profileId: 'p1',
    createdBy: 'alice',
    expiresAt: future,
    usedBy: null,
  }));
  await assertSucceeds(updateDoc(doc(as('alice'), 'profiles/p1'), {
    activeInviteCode: 'REJN2345',
  }));
  const rejoinBatch = writeBatch(bobDb);
  rejoinBatch.update(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'REJN2345',
    activeInviteCode: null,
  });
  rejoinBatch.update(doc(bobDb, 'invites/REJN2345'), { usedBy: 'bob' });
  await assertSucceeds(rejoinBatch.commit());

  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayRemove('bob'),
  }));
  await assertSucceeds(deleteDoc(doc(as('alice'), 'profiles/p1')));
});

test('interactions enforce senderUid, serverTimestamp, recipient-only updates, and single reply', async () => {
  const bobDb = await joinBob();
  // Alice creates valid interaction with serverTimestamp
  await assertSucceeds(setDoc(doc(as('alice'), 'profiles/p1/interactions/i1'), interaction('alice')));
  // Client-spoofed future createdAt is rejected
  await assertFails(setDoc(doc(as('alice'), 'profiles/p1/interactions/i_spoof'), interaction('alice', {
    createdAt: Timestamp.fromMillis(Date.now() + 365 * 86_400_000),
  })));
  // Alice cannot impersonate bob
  await assertFails(setDoc(doc(as('alice'), 'profiles/p1/interactions/i2'), interaction('bob')));
  // Bob (recipient) can mark read only
  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1/interactions/i1'), { isRead: true }));
  // Bob cannot reset isRead back to false
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1/interactions/i1'), { isRead: false }));
  // Bob can reply once with serverTimestamp
  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1/interactions/i1'), {
    isRead: true,
    replyEmoji: '💖',
    replyText: 'Makasih',
    repliedAt: serverTimestamp(),
  }));
  // Bob cannot overwrite an already-sent reply
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1/interactions/i1'), {
    isRead: true,
    replyEmoji: '😈',
    replyText: 'Edited',
    repliedAt: serverTimestamp(),
  }));
  // Bob cannot tamper with Alice's text or delete Alice's interaction
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1/interactions/i1'), { text: 'Hacked' }));
  await assertFails(deleteDoc(doc(bobDb, 'profiles/p1/interactions/i1')));
  // Alice (sender) can delete her own interaction
  await assertSucceeds(deleteDoc(doc(as('alice'), 'profiles/p1/interactions/i1')));
});

test('members can update valid selectedMascot and partnerAvatar even when historical signalUpdatedAt exists', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'profiles/p1'), {
      activeSignal: 'needHug',
      signalUpdatedAt: Timestamp.fromMillis(Date.now() - 3_600_000),
    });
  });
  const db = as('alice');
  await assertSucceeds(updateDoc(doc(db, 'profiles/p1'), {
    selectedMascot: 'lilacWave',
    partnerAvatar: 'mochaCurly',
  }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { partnerAvatar: 12345 }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), { partnerAvatar: 'x'.repeat(41) }));
});

test('members can save valid avatar studio config and strict enum checks reject invalid values', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'profiles/p1'), {
      activeSignal: 'needHug',
      signalUpdatedAt: Timestamp.fromMillis(Date.now() - 3_600_000),
    });
  });

  const validFemaleConfig = {
    basePreset: 'lilacWave',
    skinTone: 'porcelain',
    hairStyle: 'highPonytail',
    hairColor: 'lilacPastel',
    outfitStyle: 'cardigan',
    outfitColor: 'berryPink',
    faceDetail: 'cuteFreckles',
    accessory: 'hairRibbon',
    backdrop: 'blushPink',
  };
  const validMaleConfig = {
    basePreset: 'mochaCurly',
    skinTone: 'honey',
    hairStyle: 'fluffyCurly',
    hairColor: 'chestnut',
    outfitStyle: 'cozyHoodie',
    outfitColor: 'berryPink',
    faceDetail: 'lightStubble',
    accessory: 'squareGlasses',
    backdrop: 'blushPink',
  };

  const aliceDb = as('alice');
  await assertSucceeds(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: validFemaleConfig,
    maleAvatarConfig: validMaleConfig,
    mascotCustomName: 'Mochi Sayang',
    mascotVoiceStyle: 'cheerfulBright',
    selectedMascot: 'lilacWave',
    partnerAvatar: 'mochaCurly',
  }));
  await assertSucceeds(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: null,
    maleAvatarConfig: null,
    mascotCustomName: '',
    mascotVoiceStyle: 'calmWarm',
  }));

  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), { mascotCustomName: 'x'.repeat(25) }));
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: { ...validFemaleConfig, hackedKey: 'oops' },
  }));
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: { ...validFemaleConfig, hairStyle: 'invalidHair' },
  }));
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    maleAvatarConfig: { ...validMaleConfig, skinTone: 42 },
  }));
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), { mascotVoiceStyle: 'sarcasticRobot' }));
  await assertFails(updateDoc(doc(as('bob'), 'profiles/p1'), {
    femaleAvatarConfig: validFemaleConfig,
    maleAvatarConfig: validMaleConfig,
    mascotCustomName: 'Intruder',
    mascotVoiceStyle: 'sweetRomantic',
  }));
});
