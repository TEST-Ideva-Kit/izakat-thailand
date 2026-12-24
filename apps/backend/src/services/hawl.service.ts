/**
 * Hawl tracking per Shafi'i jurisprudence.
 *
 * Hawl is the lunar year (354 days) that must pass while wealth continuously
 * meets or exceeds Nisab. The clock resets if wealth drops below Nisab during
 * the year.
 *
 * For cash: Hawl starts from the date the wealth first reached Nisab.
 * For gold/silver: Hawl starts from the acquisition date.
 */
export const HAWL_LUNAR_DAYS = 354;

export interface HawlStatus {
  meetsHawl: boolean;
  daysElapsed: number;
  daysRemaining: number;
  hawlStartDate: Date;
}

export class HawlService {
  /**
   * Determines if Hawl is met for an asset given its Hawl start date and the
   * reference date (typically today or the calculation date).
   */
  checkHawl(hawlStartDate: Date, referenceDate: Date): HawlStatus {
    const msPerDay = 24 * 60 * 60 * 1000;
    const daysElapsed = Math.floor(
      (referenceDate.getTime() - hawlStartDate.getTime()) / msPerDay,
    );
    const daysRemaining = Math.max(0, HAWL_LUNAR_DAYS - daysElapsed);

    return {
      meetsHawl: daysElapsed >= HAWL_LUNAR_DAYS,
      daysElapsed,
      daysRemaining,
      hawlStartDate,
    };
  }

  /**
   * Checks Hawl given the number of elapsed days directly (used in test fixtures).
   */
  checkHawlByDays(daysElapsed: number): HawlStatus {
    const daysRemaining = Math.max(0, HAWL_LUNAR_DAYS - daysElapsed);
    const fakeStart = new Date(0);
    return {
      meetsHawl: daysElapsed >= HAWL_LUNAR_DAYS,
      daysElapsed,
      daysRemaining,
      hawlStartDate: fakeStart,
    };
  }

  /**
   * Returns the expected Hawl completion date given a start date.
   */
  getHawlCompletionDate(hawlStartDate: Date): Date {
    const msPerDay = 24 * 60 * 60 * 1000;
    return new Date(hawlStartDate.getTime() + HAWL_LUNAR_DAYS * msPerDay);
  }
}
