import { RateLimiterService } from './rate-limiter.service';

describe('RateLimiterService', () => {
  const WINDOW = 15 * 60_000;

  it('bloquea al llegar al límite y libera al pasar la ventana', () => {
    const rl = new RateLimiterService();
    const t0 = 1_000_000;
    for (let i = 0; i < 5; i++) {
      expect(rl.blockedFor(['k'], 5, WINDOW, t0 + i)).toBe(0);
      rl.record(['k'], WINDOW, t0 + i);
    }
    expect(rl.blockedFor(['k'], 5, WINDOW, t0 + 10)).toBe(15);
    expect(rl.blockedFor(['k'], 5, WINDOW, t0 + WINDOW + 5)).toBe(0);
  });

  it('bloquea si cualquiera de las claves (usuario o IP) superó el límite', () => {
    const rl = new RateLimiterService();
    for (let i = 0; i < 3; i++) rl.record(['ip:1'], WINDOW, i);
    expect(rl.blockedFor(['user:a', 'ip:1'], 3, WINDOW, 10)).toBeGreaterThan(0);
    expect(rl.blockedFor(['user:a', 'ip:2'], 3, WINDOW, 10)).toBe(0);
  });

  it('reset borra el contador', () => {
    const rl = new RateLimiterService();
    for (let i = 0; i < 3; i++) rl.record(['k'], WINDOW, i);
    rl.reset(['k']);
    expect(rl.blockedFor(['k'], 3, WINDOW, 10)).toBe(0);
  });
});
