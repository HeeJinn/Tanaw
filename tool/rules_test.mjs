// Checks firestore.rules against the local emulator. Run:
//   firebase emulators:exec --only firestore --project demo-tanaw "node tool/rules_test.mjs"
const host = process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080';
const root = 'projects/demo-tanaw/databases/(default)/documents';
const base = `http://${host}/v1/${root}`;

// The emulator accepts unsigned tokens; "owner" bypasses rules for setup.
// Uids starting with "new" have not clicked their email verification link.
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const token = (uid) => uid === 'owner' ? 'owner'
  : `${b64({ alg: 'none', typ: 'JWT' })}.${b64({ sub: uid, user_id: uid, email_verified: !uid.startsWith('new'), iat: 0, exp: 9999999999, aud: 'demo-tanaw', iss: 'https://securetoken.google.com/demo-tanaw' })}.`;
const headers = (uid) => ({ 'Content-Type': 'application/json', ...(uid ? { Authorization: `Bearer ${token(uid)}` } : {}) });

const val = (v) => Buffer.isBuffer(v) ? { bytesValue: v.toString('base64') }
  : typeof v === 'string' ? { stringValue: v }
  : typeof v === 'boolean' ? { booleanValue: v }
  : Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
const fields = (data) => Object.fromEntries(Object.entries(data).map(([k, v]) => [k, val(v)]));

// One write via commit; `now` lists fields set to the server timestamp.
async function write(uid, path, data, { now = [], mask } = {}) {
  const res = await fetch(`${base}:commit`, {
    method: 'POST', headers: headers(uid),
    body: JSON.stringify({ writes: [{
      update: { name: `${root}/${path}`, fields: fields(data) },
      ...(mask ? { updateMask: { fieldPaths: mask } } : {}),
      updateTransforms: now.map((f) => ({ fieldPath: f, setToServerValue: 'REQUEST_TIME' })),
    }] }),
  });
  return res.ok;
}
async function remove(uid, path) {
  const res = await fetch(`${base}:commit`, { method: 'POST', headers: headers(uid),
    body: JSON.stringify({ writes: [{ delete: `${root}/${path}` }] }) });
  return res.ok;
}
const read = async (uid, path) => (await fetch(`${base}/${path}`, { headers: headers(uid) })).ok;
async function list(uid, collection, where, parent) {
  const res = await fetch(`${base}${parent ? `/${parent}` : ''}:runQuery`, {
    method: 'POST', headers: headers(uid),
    body: JSON.stringify({ structuredQuery: { from: [{ collectionId: collection }],
      ...(where ? { where: { fieldFilter: { field: { fieldPath: where[0] }, op: 'EQUAL', value: val(where[1]) } } } : {}) } }),
  });
  return res.ok;
}

let failed = 0;
async function expect(label, allowed, promise) {
  const ok = await promise;
  if (ok !== allowed) failed++;
  console.log(`${ok === allowed ? 'ok  ' : 'FAIL'} ${allowed ? 'allow' : 'deny '} ${label}`);
}

await fetch(`http://${host}/emulator/v1/${root}`, { method: 'DELETE' });
await write('owner', 'barangays/bued', { name: 'Bued' });
await write('owner', 'alerts/a1', { title: 'Flood' });
await write('owner', 'users/admin', { uid: 'admin', name: 'Staff', email: 'a@x.ph', phone: '0917', role: 'admin', createdAt: 1 });
await write('owner', 'users/ben', { uid: 'ben', name: 'Ben Reyes', email: 'b@x.ph', phone: '0918', status: 'approved', createdAt: 1 });
const profile = (uid) => ({ uid, name: 'Ana Cruz', email: `${uid}@x.ph`, phone: '09171234567', createdAt: 1 });
const identity = (extra = {}) => ({ name: 'Ana Cruz', phone: '09171234567', birthDate: '2001-04-09', barangay: 'Bued',
  idType: 'PhilSys National ID', idNumber: '1234-5678-9012', status: 'pending', ...extra });
const identityKeys = ['name', 'phone', 'birthDate', 'barangay', 'idType', 'idNumber', 'status', 'submittedAt'];
const submit = (uid, extra) => write(uid, `users/${uid}`, identity(extra), { now: ['submittedAt'], mask: identityKeys });
const photo = (bytes = 200_000, contentType = 'image/jpeg', selfieBytes = 150_000) => ({
  image: Buffer.alloc(bytes, 7), ...(selfieBytes ? { selfie: Buffer.alloc(selfieBytes, 9) } : {}), contentType });
const upload = (uid, p = photo(), path = `idPhotos/${uid}`) => write(uid, path, p, { now: ['uploadedAt'] });
const decide = (uid, by, status, extra = {}) => write(uid, 'users/ana', { status, statusNote: '', reviewedBy: by, ...extra },
  { now: ['reviewedAt'], mask: ['status', 'statusNote', 'reviewedBy', 'reviewedAt'] });
const report = (uid, extra = {}) => ({ reporterUid: uid, reporterName: 'Ana', reporterPhone: '0917', type: 'flood',
  barangayName: 'Bued', details: 'Knee-deep water', status: 'pending', ...extra });
const message = (uid, fromAdmin) => ({ text: 'Hi', senderUid: uid, fromAdmin });

// Email not verified yet
await expect('signed-out read of barangays', false, read(null, 'barangays/bued'));
await expect('unverified read of barangays', false, read('newbie', 'barangays/bued'));
await expect('unverified creates own profile at sign-up', true, write('newbie', 'users/newbie', profile('newbie')));
await expect('unverified reads own profile', false, read('newbie', 'users/newbie'));
await expect('unverified uploads an ID photo', false, upload('newbie'));

// Email verified, identity not approved
await expect('create own profile', true, write('ana', 'users/ana', profile('ana')));
await expect('create profile with role admin', false, write('cy', 'users/cy', { ...profile('cy'), role: 'admin' }));
await expect('create profile already approved', false, write('cy', 'users/cy', { ...profile('cy'), status: 'approved' }));
await expect('create profile for someone else', false, write('cy', 'users/dee', profile('dee')));
await expect('give self admin role', false, write('ana', 'users/ana', { role: 'admin' }, { mask: ['role'] }));
await expect('approve self', false, decide('ana', 'ana', 'approved'));
await expect('unapproved reads barangays (ID form)', true, read('ana', 'barangays/bued'));
await expect('unapproved reads alerts', false, read('ana', 'alerts/a1'));
await expect('unapproved submits a report', false, write('ana', 'reports/rx', report('ana'), { now: ['createdAt'] }));
await expect('unapproved sends a message', false, write('ana', 'chats/ana/messages/mx', message('ana', false), { now: ['createdAt'] }));
await expect('submit identity with a bad birthdate', false, submit('ana', { birthDate: 'April 9' }));
await expect('submit identity as approved', false, submit('ana', { status: 'approved' }));
await expect('submit identity with a too-short ID number', false, submit('ana', { idNumber: '12' }));
await expect('submit identity', true, submit('ana'));
await expect('upload own ID photo', true, upload('ana'));
await expect('upload a PNG', false, upload('ana', photo(1000, 'image/png')));
await expect('upload an ID photo over 450 KB', false, upload('ana', photo(470_000)));
await expect('upload a selfie over 450 KB', false, upload('ana', photo(200_000, 'image/jpeg', 470_000)));
await expect('upload an ID photo without a selfie', false, upload('ana', photo(200_000, 'image/jpeg', 0)));
await expect('upload someone else\'s ID photo', false, upload('ben', photo(), 'idPhotos/ana'));
await expect('read own ID photo', true, read('ana', 'idPhotos/ana'));
await expect('resident reads another ID photo', false, read('ben', 'idPhotos/ana'));
await expect('admin reads the ID photo', true, read('admin', 'idPhotos/ana'));
await expect('resident lists pending sign-ups', false, list('ben', 'users', ['status', 'pending']));
await expect('admin lists pending sign-ups', true, list('admin', 'users', ['status', 'pending']));
await expect('read another profile', false, read('ben', 'users/ana'));

// Admin decides
await expect('admin approves in someone else\'s name', false, decide('admin', 'ben', 'approved'));
await expect('admin sets a bogus status', false, decide('admin', 'admin', 'verified'));
await expect('admin approves', true, decide('admin', 'admin', 'approved'));
await expect('admin deletes the ID photo', true, remove('admin', 'idPhotos/ana'));

// Approved
await expect('approved reads alerts', true, read('ana', 'alerts/a1'));
await expect('approved uploads another ID photo', false, upload('ana'));
await expect('approved changes verified name', false, write('ana', 'users/ana', { name: 'Someone Else' }, { mask: ['name'] }));
await expect('approved resubmits identity', false, submit('ana', { name: 'Someone Else' }));
await expect('approved changes phone', true, write('ana', 'users/ana', { phone: '09999999999' }, { mask: ['phone'] }));

// Old account with no profile doc submits directly
await expect('old account creates profile with identity', true,
  write('leo', 'users/leo', { uid: 'leo', email: 'l@x.ph', createdAt: 1, ...identity() }, { now: ['submittedAt'] }));
await expect('old account creates profile already approved', false,
  write('max', 'users/max', { uid: 'max', email: 'm@x.ph', createdAt: 1, ...identity({ status: 'approved' }) }, { now: ['submittedAt'] }));
await expect('owner withdraws own ID photo', true, remove('leo', 'idPhotos/leo'));

// Reports (ana and ben are approved residents)
await expect('submit own report', true, write('ana', 'reports/r1', report('ana'), { now: ['createdAt'] }));
await expect('submit earthquake report', false, write('ana', 'reports/r2', report('ana', { type: 'earthquake' }), { now: ['createdAt'] }));
await expect('submit report as someone else', false, write('ben', 'reports/r3', report('ana'), { now: ['createdAt'] }));
await expect('submit report already resolved', false, write('ana', 'reports/r4', report('ana', { status: 'resolved' }), { now: ['createdAt'] }));
await expect('submit report with fake time', false, write('ana', 'reports/r5', { ...report('ana'), createdAt: 1 }));
await expect('read own report', true, read('ana', 'reports/r1'));
await expect('read another resident\'s report', false, read('ben', 'reports/r1'));
await expect('list own reports', true, list('ana', 'reports', ['reporterUid', 'ana']));
await expect('list all reports as resident', false, list('ana', 'reports'));
await expect('admin lists all reports', true, list('admin', 'reports'));
await expect('resident resolves own report', false, write('ana', 'reports/r1', { status: 'resolved' }, { mask: ['status'] }));
await expect('admin sets report status', true, write('admin', 'reports/r1', { status: 'reviewing' }, { mask: ['status'] }));
await expect('admin sets bogus report status', false, write('admin', 'reports/r1', { status: 'deleted' }, { mask: ['status'] }));

// Chats
await expect('message own thread', true, write('ana', 'chats/ana/messages/m1', message('ana', false), { now: ['createdAt'] }));
await expect('update own thread', true, write('ana', 'chats/ana', { userName: 'Ana', lastMessage: 'Hi' }, { now: ['updatedAt'] }));
await expect('resident poses as admin', false, write('ana', 'chats/ana/messages/m2', message('ana', true), { now: ['createdAt'] }));
await expect('message someone else\'s thread', false, write('ben', 'chats/ana/messages/m3', message('ben', false), { now: ['createdAt'] }));
await expect('read someone else\'s messages', false, list('ben', 'messages', null, 'chats/ana'));
await expect('admin replies', true, write('admin', 'chats/ana/messages/m4', message('admin', true), { now: ['createdAt'] }));
await expect('admin reply not marked admin', false, write('admin', 'chats/ana/messages/m5', message('admin', false), { now: ['createdAt'] }));
await expect('resident lists all threads', false, list('ana', 'chats'));
await expect('admin lists all threads', true, list('admin', 'chats'));
await expect('read own messages', true, read('ana', 'chats/ana/messages/m1'));
await expect('list own messages', true, list('ana', 'messages', null, 'chats/ana'));
await expect('admin lists a resident\'s messages', true, list('admin', 'messages', null, 'chats/ana'));

console.log(failed ? `\n${failed} rule check(s) failed` : '\nAll rule checks passed');
process.exit(failed ? 1 : 0);
