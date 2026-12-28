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
      versionCode: 5,
      versionName: '1.0.4',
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
  createdAt: Timestamp.now(),
  isRead: false,
  ...extra,
});

test('user can only access their own user doc with valid schema', async () => {
  await assertSucceeds(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: 'p1' }));
  await assertFails(setDoc(doc(as('alice'), 'users/alice'), { activeProfileId: 123 }));
  await assertFails(setDoc(doc(as('alice'), 'users/alice'), { hacked: true }));
  await assertFails(getDoc(doc(as('bob'), 'users/alice')));
});

test('stranger cannot read profile or days', async () => {
  await assertFails(getDoc(doc(as('bob'), 'profiles/p1')));
  await assertFails(getDoc(doc(as('bob'), 'profiles/p1/days/2026-10-15')));
});

test('member can write a valid day and invalid date/fields are rejected', async () => {
  const db = as('alice');
  await assertSucceeds(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice')));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/invalid'), day('alice', { date: 'invalid' })));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('bob')));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-16'), day('alice')));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice', { hacked: true })));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice', { note: 'x'.repeat(2001) })));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice', { flow: 'unknown' })));
  await assertFails(setDoc(doc(db, 'profiles/p1/days/2026-10-15'), day('alice', { selfCareCompleted: ['arbitrary_unbounded_payload'] })));
});

test('dead lastInteraction field cannot be written by profile members', async () => {
  const db = as('alice');
  await assertFails(updateDoc(doc(db, 'profiles/p1'), {
    lastInteraction: { payload: 'x'.repeat(500) },
  }));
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
});

test('valid single-use invite requires atomic batch join + invite consumption and blocks 3rd member', async () => {
  const bobDb = as('bob');
  await assertSucceeds(getDoc(doc(bobDb, 'invites/ABCD2345')));
  // Non-atomic profile update without consuming invite MUST fail
  await assertFails(updateDoc(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
  }));
  // Atomic batch consuming invite succeeds
  const batch = writeBatch(bobDb);
  batch.update(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
  });
  batch.update(doc(bobDb, 'invites/ABCD2345'), { usedBy: 'bob' });
  await assertSucceeds(batch.commit());
  await assertSucceeds(setDoc(doc(bobDb, 'profiles/p1/days/2026-10-15'), day('bob')));

  // Third user cannot join using already-used invite or exceed 2-member cap
  await assertFails(getDoc(doc(as('charlie'), 'invites/ABCD2345')));
  await assertFails(updateDoc(doc(as('charlie'), 'profiles/p1'), {
    memberUids: arrayUnion('charlie'),
    joinedWithCode: 'ABCD2345',
  }));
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

test('owner can remove partner, partner can leave, and owner can delete profile', async () => {
  const bobDb = as('bob');
  const batch = writeBatch(bobDb);
  batch.update(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
  });
  batch.update(doc(bobDb, 'invites/ABCD2345'), { usedBy: 'bob' });
  await assertSucceeds(batch.commit());
  await assertFails(deleteDoc(doc(bobDb, 'profiles/p1')));
  await assertSucceeds(updateDoc(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayRemove('bob'),
  }));
  await assertSucceeds(deleteDoc(doc(as('alice'), 'profiles/p1')));
});

test('interactions enforce senderUid, recipient-only updates, and schema validation', async () => {
  const bobDb = as('bob');
  const batch = writeBatch(bobDb);
  batch.update(doc(bobDb, 'profiles/p1'), {
    memberUids: arrayUnion('bob'),
    joinedWithCode: 'ABCD2345',
  });
  batch.update(doc(bobDb, 'invites/ABCD2345'), { usedBy: 'bob' });
  await assertSucceeds(batch.commit());
  // Alice creates valid interaction
  await assertSucceeds(setDoc(doc(as('alice'), 'profiles/p1/interactions/i1'), interaction('alice')));
  // Alice cannot impersonate bob
  await assertFails(setDoc(doc(as('alice'), 'profiles/p1/interactions/i2'), interaction('bob')));
  // Bob (recipient) can mark read & reply
  await assertSucceeds(updateDoc(doc(as('bob'), 'profiles/p1/interactions/i1'), {
    isRead: true,
    replyEmoji: '💖',
    replyText: 'Makasih',
    repliedAt: Timestamp.now(),
  }));
  // Bob cannot tamper with Alice's text
  await assertFails(updateDoc(doc(as('bob'), 'profiles/p1/interactions/i1'), {
    text: 'Hacked',
  }));
  // Bob cannot delete Alice's interaction
  await assertFails(deleteDoc(doc(as('bob'), 'profiles/p1/interactions/i1')));
});

test('app_config is publicly readable and not writable by clients', async () => {
  await assertSucceeds(getDoc(doc(as('bob'), 'app_config/version')));
  await assertFails(setDoc(doc(as('bob'), 'app_config/version'), { versionCode: 99 }));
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
  await assertFails(updateDoc(doc(db, 'profiles/p1'), {
    partnerAvatar: 12345,
  }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), {
    partnerAvatar: 'x'.repeat(41),
  }));
});

test('members can save valid avatar studio config even with historical signalUpdatedAt and invalid studio writes are rejected', async () => {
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

  // Positive: member saves complete avatar studio payload alongside legacy fields
  await assertSucceeds(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: validFemaleConfig,
    maleAvatarConfig: validMaleConfig,
    mascotCustomName: 'Mochi Sayang',
    mascotVoiceStyle: 'cheerfulBright',
    selectedMascot: 'lilacWave',
    partnerAvatar: 'mochaCurly',
  }));

  // Positive: clearing optional fields to null / empty string succeeds
  await assertSucceeds(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: null,
    maleAvatarConfig: null,
    mascotCustomName: '',
    mascotVoiceStyle: 'calmWarm',
  }));

  // Negative: mascotCustomName exceeding 24 characters is rejected
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    mascotCustomName: 'x'.repeat(25),
  }));

  // Negative: unknown key inside femaleAvatarConfig is rejected
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: {
      ...validFemaleConfig,
      hackedKey: 'oops',
    },
  }));

  // Negative: avatar config field exceeding 32 chars or wrong type is rejected
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    femaleAvatarConfig: {
      ...validFemaleConfig,
      hairStyle: 'x'.repeat(33),
    },
  }));
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    maleAvatarConfig: {
      ...validMaleConfig,
      skinTone: 42,
    },
  }));

  // Negative: invalid mascotVoiceStyle enum value is rejected
  await assertFails(updateDoc(doc(aliceDb, 'profiles/p1'), {
    mascotVoiceStyle: 'sarcasticRobot',
  }));

  // Negative: non-member cannot write avatar studio fields
  await assertFails(updateDoc(doc(as('bob'), 'profiles/p1'), {
    femaleAvatarConfig: validFemaleConfig,
    maleAvatarConfig: validMaleConfig,
    mascotCustomName: 'Intruder',
    mascotVoiceStyle: 'sweetRomantic',
  }));
});
