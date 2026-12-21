import assert from "node:assert/strict";
import test from "node:test";
import { cvLimitBytes, hasSavedCv } from "./cvRules.js";

test("a saved PDF, a structured entry or any populated CV field allows applying", () => {
  assert.equal(hasSavedCv({ filename: "cv.pdf" }), true);
  assert.equal(hasSavedCv({ fields: { entries: [{ title: "Internship" }] } }), true);
  for (const key of ["summary", "experience", "education", "skills"]) {
    assert.equal(hasSavedCv({ fields: { [key]: "Example" } }), true, key);
  }
  assert.equal(cvLimitBytes, 10 * 1024 * 1024);
});

test("a missing or blank CV does not count", () => {
  assert.equal(hasSavedCv(null), false);
  assert.equal(hasSavedCv({ fields: { summary: "  ", entries: [], education: null } }), false);
});
