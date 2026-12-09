const request = require('supertest');
const { setupTestDb, createTestUser, TINY_PNG_BUFFER } = require('./setup');
const app = require('../src/app');
const { sequelize } = require('../src/models');

describe('CINAX Community, Photo Comments & Socket Isolation', () => {
  let user1Token;
  let user2Token;
  let user1Id;

  beforeAll(async () => {
    await setupTestDb();
    const u1 = await createTestUser({
      roleName: 'user',
      fullName: 'Alex Laundry',
      username: 'alexlaundry',
      email: 'alex@community.local',
    });
    user1Id = u1.id;

    await createTestUser({
      roleName: 'user',
      fullName: 'James Clean',
      username: 'jamesclean',
      email: 'james@community.local',
    });

    const l1 = await request(app).post('/api/auth/login').send({
      identifier: 'alexlaundry',
      password: 'Password123!',
    });
    user1Token = l1.body.data.accessToken;

    const l2 = await request(app).post('/api/auth/login').send({
      identifier: 'jamesclean',
      password: 'Password123!',
    });
    user2Token = l2.body.data.accessToken;
  });

  afterAll(async () => {
    await sequelize.close();
  });

  it('attaches User 2 comment photo strictly to User 2 comment without replacing User 1 post photo', async () => {
    // User 1 publishes post with original clothes photo
    const postRes = await request(app)
      .post('/api/community/posts')
      .set('Authorization', `Bearer ${user1Token}`)
      .field('title', 'Super Fast Laundry Service!')
      .field('description', 'My clothes were cleaned beautifully!')
      .field('rating', '5')
      .field('duration_minutes', '5')
      .field('service_name', 'Express Laundry')
      .attach('images', TINY_PNG_BUFFER, 'alex-clothes.png');

    expect(postRes.status).toBe(201);
    const post = postRes.body.data;
    expect(post.images).toHaveLength(1);
    const originalPostImagePath = post.images[0].image_path;
    expect(originalPostImagePath).toMatch(/^\/uploads\/community\//);

    // User 2 adds a photo comment on User 1's post
    const commentRes = await request(app)
      .post(`/api/community/posts/${post.id}/comments`)
      .set('Authorization', `Bearer ${user2Token}`)
      .field('comment_text', 'Mine looks amazing too!')
      .attach('images', TINY_PNG_BUFFER, 'james-clothes.png');

    expect(commentRes.status).toBe(201);
    const comment = commentRes.body.data;
    expect(comment.images).toHaveLength(1);
    expect(comment.images[0].comment_id).toBe(comment.id);
    expect(comment.images[0].image_path).toMatch(/^\/uploads\/comments\//);

    // Fetch full post and verify User 1's image is intact & User 2's image lives under User 2's comment
    const fetchRes = await request(app)
      .get(`/api/community/posts/${post.id}`)
      .set('Authorization', `Bearer ${user2Token}`);

    expect(fetchRes.status).toBe(200);
    const fetchedPost = fetchRes.body.data;
    expect(fetchedPost.images).toHaveLength(1);
    expect(fetchedPost.images[0].image_path).toBe(originalPostImagePath);
    expect(fetchedPost.comments).toHaveLength(1);
    expect(fetchedPost.comments[0].images).toHaveLength(1);
    expect(fetchedPost.comments[0].images[0].image_path).toBe(comment.images[0].image_path);

    // User 1 replies to User 2's comment
    const replyRes = await request(app)
      .post(`/api/community/posts/${post.id}/comments`)
      .set('Authorization', `Bearer ${user1Token}`)
      .send({
        parent_id: comment.id,
        comment_text: 'Thank you! Express Laundry is super reliable.',
      });
    expect(replyRes.status).toBe(201);
    expect(replyRes.body.data.parent_id).toBe(comment.id);

    // User 2 likes post & follows User 1
    const likeRes = await request(app)
      .post(`/api/community/posts/${post.id}/like`)
      .set('Authorization', `Bearer ${user2Token}`);
    expect(likeRes.status).toBe(200);
    expect(likeRes.body.data.liked).toBe(true);

    const followRes = await request(app)
      .post(`/api/community/users/${user1Id}/follow`)
      .set('Authorization', `Bearer ${user2Token}`);
    expect(followRes.status).toBe(200);
    expect(followRes.body.data.following).toBe(true);

    // User 2 cannot delete User 1's post
    const forbiddenDel = await request(app)
      .delete(`/api/community/posts/${post.id}`)
      .set('Authorization', `Bearer ${user2Token}`);
    expect(forbiddenDel.status).toBe(403);
  });
});
