const generateOrderCode = (sequenceNumber) => {
  const padded = String(sequenceNumber).padStart(5, '0');
  return `CINAX-${padded}`;
};

const generateTransactionRef = (prefix = 'TRX') => {
  const now = new Date();
  const y = now.getFullYear();
  const m = String(now.getMonth() + 1).padStart(2, '0');
  const d = String(now.getDate()).padStart(2, '0');
  const rand = Math.random().toString(36).substring(2, 8).toUpperCase();
  return `${prefix}-${y}${m}${d}-${rand}`;
};

module.exports = {
  generateOrderCode,
  generateTransactionRef,
};
