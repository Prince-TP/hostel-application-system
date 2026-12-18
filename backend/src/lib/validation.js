const { fail } = require('./errors');

function validate(data, rules) {
  const errors = {};
  const result = {};
  for (const [key, rule] of Object.entries(rules)) {
    const present = Object.prototype.hasOwnProperty.call(data || {}, key);
    let value = present ? data[key] : undefined;
    if (rule.required && (!present || value === null || value === '')) {
      errors[key] = [`The ${key.replace(/_/g, ' ')} field is required.`];
      continue;
    }
    if (!present && !rule.required) continue;
    if (value === null && rule.nullable) {
      result[key] = null;
      continue;
    }
    if (value === undefined) continue;
    if (rule.type === 'string') {
      if (typeof value !== 'string') {
        errors[key] = [`The ${key.replace(/_/g, ' ')} must be a string.`];
        continue;
      }
      value = value.trim();
      if (rule.required && value.length === 0) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} field is required.`];
        continue;
      }
      if (rule.max && value.length > rule.max) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} may not be greater than ${rule.max} characters.`];
        continue;
      }
      if (rule.min && value.length < rule.min) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} must be at least ${rule.min} characters.`];
        continue;
      }
      if (rule.email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value)) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} must be a valid email address.`];
        continue;
      }
      if (rule.confirmed) {
        const confirmation = data[`${key}_confirmation`] ?? data.confirmation;
        if (value !== confirmation) {
          errors[key] = [`The ${key.replace(/_/g, ' ')} confirmation does not match.`];
          continue;
        }
      }
      result[key] = value;
      continue;
    }
    if (rule.type === 'integer') {
      const parsed = Number(value);
      if (!Number.isInteger(parsed) || (rule.min !== undefined && parsed < rule.min) || (rule.max !== undefined && parsed > rule.max)) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} must be a valid integer.`];
        continue;
      }
      result[key] = parsed;
      continue;
    }
    if (rule.type === 'number') {
      const parsed = Number(value);
      if (!Number.isFinite(parsed) || (rule.min !== undefined && parsed < rule.min) || (rule.greaterThanZero && parsed <= 0)) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} must be a valid number.`];
        continue;
      }
      result[key] = parsed;
      continue;
    }
    if (rule.type === 'boolean') {
      if (![true, false, 1, 0, '1', '0'].includes(value)) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} field must be true or false.`];
        continue;
      }
      result[key] = value === true || value === 1 || value === '1';
      continue;
    }
    if (rule.type === 'array') {
      if (!Array.isArray(value) || (rule.minItems && value.length < rule.minItems)) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} must be an array.`];
        continue;
      }
      result[key] = value;
      continue;
    }
    if (rule.type === 'date') {
      const date = new Date(value);
      if (Number.isNaN(date.getTime())) {
        errors[key] = [`The ${key.replace(/_/g, ' ')} is not a valid date.`];
        continue;
      }
      result[key] = date;
      continue;
    }
    if (rule.type === 'enum') {
      if (!rule.values.includes(value)) {
        errors[key] = [`The selected ${key.replace(/_/g, ' ')} is invalid.`];
        continue;
      }
      result[key] = value;
      continue;
    }
    result[key] = value;
  }
  if (Object.keys(errors).length) fail(422, 'The given data was invalid.', errors);
  return result;
}

function safeId(value, label = 'id') {
  const id = Number(value);
  if (!Number.isInteger(id) || id < 1) fail(404, `${label} not found.`);
  return id;
}

module.exports = { validate, safeId };
