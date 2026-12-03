/**
 * Throws an error the API turns into a JSON reply with this HTTP status, so
 * the player sees [message] (see the error handler in app.js).
 */
export function fail(message, status = 400) {
  throw Object.assign(new Error(message), { status });
}
