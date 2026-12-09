export type ReminderStatus = "upcoming" | "due_soon" | "overdue" | "serviced";

export interface WearEvaluationInput {
  currentOdometer: number | null;
  lastServicedOdometer: number | null;
  intervalKm: number;
  lastServicedDate: Date | string;
  intervalDays: number;
  referenceDate?: Date;
}

export interface WearEvaluationResult {
  status: ReminderStatus;
  remainingKm: number | null;
  remainingDays: number;
  wearRatio: number;
}

/**
 * Evaluates dual-condition trigger: whichever threshold arrives first (distance or calendar days).
 * Supports vehicles with broken/unknown odometers (currentOdometer === null) via calendar fallback.
 */
export function evaluateReminderStatus(
  input: WearEvaluationInput
): WearEvaluationResult {
  const now = input.referenceDate ?? new Date();
  const lastDate =
    input.lastServicedDate instanceof Date
      ? input.lastServicedDate
      : new Date(input.lastServicedDate);

  const msPerDay = 1000 * 60 * 60 * 24;
  const elapsedDays = Math.max(
    0,
    Math.floor((now.getTime() - lastDate.getTime()) / msPerDay)
  );
  const remainingDays = input.intervalDays - elapsedDays;
  const timeRatio = elapsedDays / input.intervalDays;

  let distanceRatio = 0;
  let remainingKm: number | null = null;

  if (
    input.currentOdometer !== null &&
    input.lastServicedOdometer !== null &&
    input.intervalKm > 0
  ) {
    const elapsedKm = Math.max(
      0,
      input.currentOdometer - input.lastServicedOdometer
    );
    remainingKm = input.intervalKm - elapsedKm;
    distanceRatio = elapsedKm / input.intervalKm;
  }

  const wearRatio = Math.max(distanceRatio, timeRatio);

  let status: ReminderStatus = "upcoming";
  if (wearRatio >= 1.0 || remainingDays <= 0 || (remainingKm !== null && remainingKm <= 0)) {
    status = "overdue";
  } else if (wearRatio >= 0.8 || remainingDays <= 7) {
    status = "due_soon";
  }

  return {
    status,
    remainingKm,
    remainingDays,
    wearRatio: Number(wearRatio.toFixed(3)),
  };
}
