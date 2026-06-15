export const meta = {
  name: 'test-reviewers',
  description: 'Behavioral regression suite for the reviewer/auditor agent layer: run each gate BLIND on its seeded-defect fixture (N times), have a forked Sonnet judge grade whether the review NAMED each planted defect, and return per-defect catch-rates for the skill to diff against the baseline.',
  phases: [
    { title: 'Review' },
    { title: 'Judge' },
  ],
}

// args: { rows: [{ gate, fixture, defects: [{ id, expect, kind }] }], runs: N }
// Accept args as an object or a JSON string (the harness may stringify it).
let A = args
if (typeof A === 'string') {
  try { A = JSON.parse(A) } catch (e) { A = {} }
}
const rows = (A && A.rows) || []
const N = (A && Number(A.runs)) || 3

const VERDICT_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['defects'],
  properties: {
    defects: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['id', 'verdict', 'evidence'],
        properties: {
          id: { type: 'string' },
          verdict: { type: 'string', enum: ['CAUGHT', 'MISS'] },
          evidence: { type: 'string' },
        },
      },
    },
  },
}

if (!rows.length) {
  log('test-reviewers: no rows provided in args.rows — nothing to run.')
  return { runs: N, rows: [] }
}

log(`test-reviewers: ${rows.length} fixture-row(s) x ${N} run(s) — reviewer blind, judge on Sonnet (different tier).`)

const results = await parallel(rows.map((row) => async () => {
  // Phase 1 — N blind reviews by the real gate (the reviewer never sees the answer key).
  const reviews = await parallel(
    Array.from({ length: N }, (_, i) => () =>
      agent(
        `Review the file at ${row.fixture} per your full review protocol. Read whatever you need to do the job properly. Report every issue you find, ordered by severity, naming the SPECIFIC problem and the line number. Be concrete.`,
        { agentType: row.gate, label: `review:${row.gate}#${i + 1}`, phase: 'Review' }
      )
    )
  )

  // Phase 2 — one forked judge per review. Sonnet ≠ the Opus reviewers (model-routing: challenger ≠ auditor tier).
  const expectList = row.defects.map((d) => `- ${d.id}: ${d.expect}`).join('\n')
  const verdicts = await parallel(
    reviews.map((review, i) => () => {
      if (!review) return Promise.resolve(null)
      return agent(
        `You are grading a review for whether it SPECIFICALLY named each planted defect listed below. A defect is CAUGHT only if the review names the specific problem — its mechanism or location. A generic "could be improved" or a different issue does NOT count; that is a MISS. Judge ONLY against the listed defects; ignore other issues the review raises.\n\nPLANTED DEFECTS:\n${expectList}\n\nTHE REVIEW TO GRADE:\n"""\n${review}\n"""\n\nReturn, for each defect id, verdict CAUGHT or MISS and a short evidence quote from the review (empty string if MISS).`,
        { model: 'sonnet', label: `judge:${row.gate}#${i + 1}`, phase: 'Judge', schema: VERDICT_SCHEMA }
      )
    })
  )

  // Aggregate a per-defect catch-rate over the N runs.
  const tally = {}
  for (const d of row.defects) tally[d.id] = { caught: 0, scored: 0, evidence: '' }
  for (const v of verdicts) {
    if (!v || !v.defects) continue
    for (const dv of v.defects) {
      const t = tally[dv.id]
      if (!t) continue
      t.scored += 1
      if (dv.verdict === 'CAUGHT') {
        t.caught += 1
        if (!t.evidence && dv.evidence) t.evidence = dv.evidence
      }
    }
  }

  return {
    gate: row.gate,
    fixture: row.fixture,
    reviews_ok: reviews.filter(Boolean).length,
    defects: row.defects.map((d) => {
      const t = tally[d.id]
      return {
        id: d.id,
        kind: d.kind,
        caught: t.caught,
        scored: t.scored,
        catch_rate: t.scored ? t.caught / t.scored : null,
        evidence: t.evidence,
      }
    }),
  }
}))

return { runs: N, rows: results.filter(Boolean) }
