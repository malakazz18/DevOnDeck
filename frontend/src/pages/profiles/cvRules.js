export const cvLimitMb = 10;
export const cvLimitBytes = cvLimitMb * 1024 * 1024;

export function hasSavedCv(cv) {
  const fields = cv?.fields;
  return Boolean(cv?.filename?.trim() || fields?.entries?.length ||
    [fields?.summary, fields?.experience, fields?.education, fields?.skills]
      .some(value => value?.trim()));
}
