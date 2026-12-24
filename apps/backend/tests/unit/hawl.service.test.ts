import { HawlService, HAWL_LUNAR_DAYS } from '../../src/services/hawl.service';

describe('HawlService', () => {
  const service = new HawlService();

  describe('HAWL_LUNAR_DAYS constant', () => {
    it('is 354 days (Islamic lunar year)', () => {
      expect(HAWL_LUNAR_DAYS).toBe(354);
    });
  });

  describe('checkHawlByDays', () => {
    it('returns meetsHawl=true when exactly 354 days have elapsed', () => {
      const result = service.checkHawlByDays(354);
      expect(result.meetsHawl).toBe(true);
      expect(result.daysElapsed).toBe(354);
      expect(result.daysRemaining).toBe(0);
    });

    it('returns meetsHawl=false when 353 days have elapsed (one day short)', () => {
      const result = service.checkHawlByDays(353);
      expect(result.meetsHawl).toBe(false);
      expect(result.daysRemaining).toBe(1);
    });

    it('returns meetsHawl=true when more than 354 days have elapsed', () => {
      const result = service.checkHawlByDays(400);
      expect(result.meetsHawl).toBe(true);
      expect(result.daysRemaining).toBe(0);
    });

    it('returns meetsHawl=false when 0 days have elapsed', () => {
      const result = service.checkHawlByDays(0);
      expect(result.meetsHawl).toBe(false);
      expect(result.daysElapsed).toBe(0);
      expect(result.daysRemaining).toBe(354);
    });

    it('returns meetsHawl=false when 200 days have elapsed', () => {
      const result = service.checkHawlByDays(200);
      expect(result.meetsHawl).toBe(false);
      expect(result.daysRemaining).toBe(154);
    });
  });

  describe('checkHawl', () => {
    it('correctly calculates days between two dates', () => {
      const start = new Date('2025-01-01');
      const end = new Date('2026-01-20'); // 384 days later
      const result = service.checkHawl(start, end);
      expect(result.meetsHawl).toBe(true);
      expect(result.daysElapsed).toBe(384);
    });

    it('returns false when reference date is before Hawl completion', () => {
      const start = new Date('2025-01-01');
      const end = new Date('2025-06-01'); // ~150 days
      const result = service.checkHawl(start, end);
      expect(result.meetsHawl).toBe(false);
    });

    it('returns true when reference date is exactly the Hawl completion date', () => {
      const start = new Date('2025-01-01T00:00:00.000Z');
      const end = new Date(start.getTime() + 354 * 24 * 60 * 60 * 1000);
      const result = service.checkHawl(start, end);
      expect(result.meetsHawl).toBe(true);
      expect(result.daysElapsed).toBe(354);
    });
  });

  describe('getHawlCompletionDate', () => {
    it('returns a date exactly 354 days after the start date', () => {
      const start = new Date('2025-01-01T00:00:00.000Z');
      const completion = service.getHawlCompletionDate(start);
      const expectedMs = start.getTime() + 354 * 24 * 60 * 60 * 1000;
      expect(completion.getTime()).toBe(expectedMs);
    });
  });
});
