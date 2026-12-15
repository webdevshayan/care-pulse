/**
 * Small formatting helpers shared across the dashboard.
 * Deliberately plain JavaScript (no TypeScript) so the helpers stay portable;
 * types are documented with JSDoc. All output is locale-stable (English).
 */

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

const DATE_ONLY_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

/**
 * Parse an ISO date or datetime string. Date-only strings (YYYY-MM-DD) are
 * parsed as local calendar dates so they never shift a day across time zones;
 * full datetime strings are parsed with the platform Date parser.
 * @param {string} iso
 * @returns {Date}
 */
function parseIso(iso) {
  if (DATE_ONLY_PATTERN.test(iso)) {
    const [year, month, day] = iso.split('-').map(Number);
    return new Date(year, month - 1, day);
  }
  return new Date(iso);
}

/**
 * @param {string} iso
 * @returns {string} e.g. "Mar 14, 2025"
 */
export function formatDate(iso) {
  const date = parseIso(iso);
  return `${MONTHS[date.getMonth()]} ${date.getDate()}, ${date.getFullYear()}`;
}

/**
 * @param {string} iso
 * @returns {string} e.g. "8:05 AM" or "5:45 PM"
 */
export function formatTime(iso) {
  const date = parseIso(iso);
  const hours24 = date.getHours();
  const minutes = String(date.getMinutes()).padStart(2, '0');
  const meridiem = hours24 >= 12 ? 'PM' : 'AM';
  const hours12 = hours24 % 12 === 0 ? 12 : hours24 % 12;
  return `${hours12}:${minutes} ${meridiem}`;
}

/**
 * @param {number} cents
 * @returns {string} e.g. "$1,234.56" or "-$25.00"
 */
export function formatCurrency(cents) {
  const amount = Math.abs(cents) / 100;
  const [whole, fraction] = amount.toFixed(2).split('.');
  const grouped = whole.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  const sign = cents < 0 ? '-' : '';
  return `${sign}$${grouped}.${fraction}`;
}

/**
 * @param {string} iso
 * @param {Date} [now]
 * @returns {string} "just now", "3m ago", "2h ago", "4d ago" or a formatted date
 */
export function relativeTime(iso, now = new Date()) {
  const diffMs = Math.max(0, now.getTime() - parseIso(iso).getTime());
  const seconds = Math.floor(diffMs / 1000);
  if (seconds < 60) return 'just now';
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${minutes}m ago`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours}h ago`;
  const days = Math.floor(hours / 24);
  if (days < 7) return `${days}d ago`;
  return formatDate(iso);
}

/**
 * @param {Date} [date]
 * @returns {string} YYYY-MM-DD, suitable for <input type="date">
 */
export function formatDateInput(date = new Date()) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}
