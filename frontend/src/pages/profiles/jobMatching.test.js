import { test } from "node:test";
import assert from "node:assert/strict";
import { activeListings, cvContent, rankJobs } from "./jobMatching.js";

const today = "2026-12-17";
const offer = { id: 4, status: "PUBLISHED", requiredSkills: ["Java", "SQL", "React"] };

test("public listings show published offers even when the older jobs list is empty", () => {
  const live = { ...offer, companyName: "Acme", contractType: "CDI", deadline: today };
  const results = activeListings([live, { ...offer, id: 5, deadline: "2026-12-16" },
    { ...offer, id: 6, status: "DRAFT" }, { ...offer, id: 7, status: "CLOSED" }], [], today);
  assert.deepEqual(results, [{ ...live, key: "offer-4", source: "offer" }]);
});

test("public listings keep both sources with overlapping IDs and consistent skill arrays", () => {
  const legacy = { id: 4, requiredSkills: "Java, SQL, ", workMode: "Remote" };
  const results = activeListings([offer], [legacy, { id: 5, requiredSkills: null }], today);
  assert.deepEqual(results.map(r => r.key), ["offer-4", "job-4", "job-5"]);
  assert.deepEqual(results.map(r => r.requiredSkills), [offer.requiredSkills, ["Java", "SQL"], []]);
  assert.equal(results[1].workMode, "Remote");
});

test("profile, saved CV entries and readable PDF text combine without double counting aliases", () => {
  const cv = cvContent({ skills: "SQL", entries: [{ description: "Built a React.js client." }] }, "JUnit 5");
  const [result] = rankJobs([{ ...offer, requiredSkills: [...offer.requiredSkills, "reactjs", "JUnit"] }],
    [], [" JAVA "], cv, today);
  assert.deepEqual(result.matched, ["Java", "SQL", "React", "JUnit"]);
  assert.equal(result.percent, 100);
  assert.deepEqual(result.missing, []);
});

test("only whole terms count, including skills with punctuation", () => {
  const requiredSkills = ["Java", "SQL", "C", "C#", "C++", ".NET", "Node.js"];
  const [result] = rankJobs([{ ...offer, requiredSkills }], [], [], "JavaScript, MySQL, C#, C++, .NET, NodeXjs", today);
  assert.deepEqual(result.missing, ["Java", "SQL", "C", "Node.js"]);
  assert.equal(result.percent, 43);
});

test("rank by percentage and keep IDs distinct across the two APIs", () => {
  const legacy = { id: 4, requiredSkills: "Java, SQL, Java" };
  const results = rankJobs([offer], [legacy], ["Java", "SQL"], "", today);
  assert.deepEqual(results.map(r => [r.key, r.percent]), [["job-4", 100], ["offer-4", 67]]);
  assert.deepEqual(results[1].missing, ["React"]);
});

test("exclude drafts, closed and expired offers while allowing the deadline day", () => {
  const results = rankJobs([{ ...offer, status: "DRAFT" }, { ...offer, status: "CLOSED" },
    { ...offer, deadline: "2026-12-16" }, { ...offer, deadline: today }], [], [], "Python", today);
  assert.equal(results.length, 1);
  assert.equal(results[0].percent, 0);
});

test("no profile or CV evidence, or no requirements, means no percentage", () => {
  assert.equal(rankJobs([offer], [], [], "", today)[0].percent, null);
  assert.equal(rankJobs([], [{ requiredSkills: ", " }], ["Java"], "", today)[0].percent, null);
});
