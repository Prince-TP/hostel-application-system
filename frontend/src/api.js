const configuredApiUrl = import.meta.env.VITE_API_URL?.trim();
const defaultApiUrl = import.meta.env.PROD
  ? 'https://hostel-application-system-y56x.vercel.app/api/v1'
  : 'http://localhost:3001/api/v1';
const apiBaseUrl = (configuredApiUrl || defaultApiUrl).replace(/\/+$/, '');
const tokenStorageKey = 'smart-hostel-token';

export class ApiError extends Error {
  constructor(message, status, errors = {}) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.errors = errors;
  }
}

export function getToken() {
  return sessionStorage.getItem(tokenStorageKey);
}

export function setToken(token) {
  if (token) sessionStorage.setItem(tokenStorageKey, token);
  else sessionStorage.removeItem(tokenStorageKey);
}

export async function api(path, options = {}) {
  const headers = new Headers(options.headers);
  headers.set('Accept', 'application/json');
  if (options.body && !headers.has('Content-Type')) {
    headers.set('Content-Type', 'application/json');
  }

  const token = getToken();
  if (token) headers.set('Authorization', `Bearer ${token}`);

  let response;
  try {
    response = await fetch(`${apiBaseUrl}${path}`, {
      ...options,
      headers,
    });
  } catch (error) {
    throw new ApiError(
      'The API could not be reached. Check the backend URL and deployment status.',
      0,
    );
  }

  let result;
  try {
    result = await response.json();
  } catch {
    throw new ApiError('The server returned an invalid response.', response.status);
  }

  if (!response.ok || result?.success === false) {
    throw new ApiError(
      result?.message || `Request failed (${response.status}).`,
      response.status,
      result?.errors || {},
    );
  }

  return result?.data ?? result;
}

export function apiErrorMessage(error) {
  const firstValidationError = Object.values(error?.errors || {}).flat()[0];
  return firstValidationError || error?.message || 'Something went wrong.';
}
