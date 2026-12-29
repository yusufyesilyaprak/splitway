// Firebase ve Frankfurter taklit edilir: testler internet ve gerçek veritabanı istemez.
jest.mock('../firebase', () => ({
  auth: { verifyIdToken: jest.fn() },
  db: { collection: jest.fn(), runTransaction: jest.fn(), recursiveDelete: jest.fn() },
}));
jest.mock('axios');

const request = require('supertest');
const axios = require('axios');
const { auth, db } = require('../firebase');
const app = require('../app');

const group = { name: 'Roma', ownerId: 'ali', memberIds: ['ali', 'ayse'], memberNames: {} };
let update;
let expenses;

const send = (method, url) => request(app)[method](url).set('Authorization', 'Bearer gecerli');
const loginAs = (uid) => auth.verifyIdToken.mockResolvedValue({ uid, email_verified: true });

beforeEach(() => {
  jest.clearAllMocks();
  loginAs('ali');
  update = jest.fn();
  expenses = [];
  const query = {
    get: async () => ({ empty: expenses.length === 0, docs: expenses.map((e) => ({ data: () => e })) }),
  };
  query.where = () => query;
  query.limit = () => query;
  const groupRef = { update, collection: () => query, get: async () => ({ exists: true, data: () => group }) };
  const missingRef = { get: async () => ({ exists: false, data: () => undefined }) };
  db.collection.mockImplementation((name) => ({
    doc: (id) => (name === 'groups' && id === 'g1' ? groupRef : missingRef),
    where: (field, op, code) => ({ limit: () => ({ code }) }),
  }));
  db.runTransaction.mockImplementation((fn) =>
    fn({
      get: async ({ code }) =>
        code === 'K7P2QX'
          ? { empty: false, docs: [{ id: 'g1', ref: groupRef, data: () => group }] }
          : { empty: true, docs: [] },
      update,
    }),
  );
});

describe('kimlik doğrulama', () => {
  test('/api/health token istemez', async () => {
    const res = await request(app).get('/api/health');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ status: 'ok' });
  });
  test('token yoksa 401', async () => {
    expect((await request(app).get('/api/convert')).status).toBe(401);
  });
  test('geçersiz token 401', async () => {
    auth.verifyIdToken.mockRejectedValue(new Error('bozuk'));
    const res = await send('get', '/api/convert');
    expect(res.status).toBe(401);
    expect(res.body.error).toBeTruthy();
  });
  test('e-postası doğrulanmamış hesap 403', async () => {
    auth.verifyIdToken.mockResolvedValue({ uid: 'ali', email_verified: false });
    expect((await send('get', '/api/groups/g1/settlement')).status).toBe(403);
  });
});

describe('gruba katılma', () => {
  const join = (code) => send('post', '/api/groups/join').send({ code });

  test('yeni üye eklenir', async () => {
    loginAs('can');
    const res = await join('k7p2qx');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ groupId: 'g1', name: 'Roma' });
    expect(update).toHaveBeenCalledTimes(1);
  });
  test('kod biçimi yanlışsa 400', async () => expect((await join('abc')).status).toBe(400));
  test('kod yoksa 404', async () => expect((await join('ZZZZZZ')).status).toBe(404));
  test('zaten üyeyse 409', async () => expect((await join('K7P2QX')).status).toBe(409));
});

describe('grup yetkileri', () => {
  test('sahip üye çıkarabilir', async () => {
    expect((await send('delete', '/api/groups/g1/members/ayse')).status).toBe(204);
    expect(update).toHaveBeenCalledTimes(1);
  });
  test('üye kendisi çıkabilir', async () => {
    loginAs('ayse');
    expect((await send('delete', '/api/groups/g1/members/ayse')).status).toBe(204);
  });
  test('ödeme yapmış üye çıkarılamaz', async () => {
    expenses = [{ paidBy: 'ayse', amountTry: 10 }];
    expect((await send('delete', '/api/groups/g1/members/ayse')).status).toBe(409);
    expect(update).not.toHaveBeenCalled();
  });
  test('sahip olmayan üye çıkaramaz ve grubu silemez', async () => {
    loginAs('ayse');
    expect((await send('delete', '/api/groups/g1/members/ali')).status).toBe(403);
    expect((await send('delete', '/api/groups/g1')).status).toBe(403);
    expect(db.recursiveDelete).not.toHaveBeenCalled();
  });
  test('sahip grubu silebilir', async () => {
    expect((await send('delete', '/api/groups/g1')).status).toBe(204);
    expect(db.recursiveDelete).toHaveBeenCalledTimes(1);
  });
  test('hesaplaşmayı sadece üyeler görür', async () => {
    expenses = [{ paidBy: 'ali', amountTry: 100 }];
    const res = await send('get', '/api/groups/g1/settlement');
    expect(res.body.transfers).toEqual([{ from: 'ayse', to: 'ali', amount: 50 }]);
    loginAs('yabanci');
    expect((await send('get', '/api/groups/g1/settlement')).status).toBe(403);
    expect((await send('get', '/api/groups/yok/settlement')).status).toBe(404);
  });
});

describe('döviz', () => {
  test('çevirir ve kuru önbellekten kullanır', async () => {
    axios.get.mockResolvedValue({ data: { rates: { TRY: 55.19 } } });
    const res = await send('get', '/api/convert?from=EUR&to=TRY&amount=50');
    expect(res.body).toEqual({ from: 'EUR', to: 'TRY', amount: 50, rate: 55.19, result: 2759.5 });
    await send('get', '/api/convert?from=EUR&to=TRY&amount=10');
    expect(axios.get).toHaveBeenCalledTimes(1);
  });
  test('geçersiz tutar 400', async () => {
    expect((await send('get', '/api/convert?from=EUR&to=TRY&amount=-5')).status).toBe(400);
  });
  test('dış servis çökerse 502', async () => {
    axios.get.mockRejectedValue(new Error('timeout'));
    expect((await send('get', '/api/convert?from=USD&to=TRY&amount=5')).status).toBe(502);
  });
});

describe('ülke arama', () => {
  test.each(['İtalya', 'italya', 'ITALY'])('%s İtalya’yı bulur', async (q) => {
    const res = await send('get', `/api/countries?q=${encodeURIComponent(q)}`);
    expect(res.body[0]).toEqual({
      name: 'İtalya', code: 'IT', currency: 'EUR', flagUrl: 'https://flagcdn.com/w160/it.png',
    });
  });
  test('tek harf 400', async () => {
    expect((await send('get', '/api/countries?q=i')).status).toBe(400);
  });
});
