#include <assert.h>
#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
typedef struct {
  unsigned cap;
  float *data;
  unsigned size;
  int *token;
  unsigned count;
  void *packets;
  unsigned used;
} Buf;
typedef struct Queue {
  pthread_mutex_t lock;
  pthread_t thread;
  int running, exit, n, allocated, epoch;
  Buf *all[8], *pending[8];
  void (*cb)(void *, struct Queue *, Buf *);
  long frames;
} Q;
int AudioObjectGetPropertyData(unsigned i, void *a, unsigned n, void *v,
                               unsigned *s, unsigned *r) {
  *r = 1;
  return 0;
}
void *run(void *p) {
  Q *q = p;
  for (;;) {
    pthread_mutex_lock(&q->lock);
    if (q->exit) {
      pthread_mutex_unlock(&q->lock);
      return NULL;
    }
    if (!q->running || !q->n) {
      pthread_mutex_unlock(&q->lock);
      usleep(500);
      continue;
    }
    Buf *b = q->pending[0];
    int epoch = q->epoch;
    unsigned frames = b->size / 8;
    pthread_mutex_unlock(&q->lock);
    usleep(frames * 1000000u / 48000);
    pthread_mutex_lock(&q->lock);
    if (epoch == q->epoch && q->running) {
      assert(q->n > 0 && q->pending[0] == b);
      q->n--;
      for (int j = 0; j < q->n; j++)
        q->pending[j] = q->pending[j + 1];
      q->frames += frames;
      q->cb(0, q, b);
    }
    pthread_mutex_unlock(&q->lock);
  }
}
int AudioQueueNewOutput(double *f, void *cb, void *d, void *l, void *m,
                        unsigned flags, Q **to) {
  if (*f != 48000)
    return -1;
  Q *q = calloc(1, sizeof(Q));
  *to = q;
  q->cb = cb;
  pthread_mutex_init(&q->lock, NULL);
  return pthread_create(&q->thread, 0, run, q);
}
int AudioQueueAllocateBuffer(Q *q, unsigned cap, Buf **to) {
  assert(cap == 7680 && q->allocated < 8);
  Buf *b = calloc(1, sizeof(Buf));
  *to = q->all[q->allocated++] = b;
  b->cap = cap;
  b->data = malloc(cap);
  return 0;
}
int AudioQueueEnqueueBuffer(Q *q, Buf *b, unsigned n, void *d) {
  pthread_mutex_lock(&q->lock);
  assert(q->n < 8 && b->size <= b->cap && b->size && b->size % 8 == 0);
  for (unsigned i = 0; i < b->size / 4; i++)
    assert(isfinite(b->data[i]) && fabs(b->data[i]) <= 1.001);
  q->pending[q->n++] = b;
  pthread_mutex_unlock(&q->lock);
  return 0;
}
int AudioQueueStart(Q *q, void *t) {
  pthread_mutex_lock(&q->lock);
  q->running = 1;
  pthread_mutex_unlock(&q->lock);
  return 0;
}
int AudioQueuePause(Q *q) {
  pthread_mutex_lock(&q->lock);
  q->running = 0;
  pthread_mutex_unlock(&q->lock);
  return 0;
}
int AudioQueueStop(Q *q, uint8_t b) {
  pthread_mutex_lock(&q->lock);
  q->running = q->n = 0;
  q->epoch++;
  pthread_mutex_unlock(&q->lock);
  return 0;
}
int AudioQueueDispose(Q *q, uint8_t b) {
  pthread_mutex_lock(&q->lock);
  q->exit = 1;
  pthread_mutex_unlock(&q->lock);
  pthread_join(q->thread, 0);
  pthread_mutex_destroy(&q->lock);
  fprintf(stderr, "simulated frames %ld\n", q->frames);
  for (int j = 0; j < q->allocated; j++) {
    free(q->all[j]->data);
    free(q->all[j]);
  }
  free(q);
  return 0;
}
