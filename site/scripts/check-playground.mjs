import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

// The guided steps depend on this specific recording. Catch drift on regeneration.
const read = file => readFileSync(new URL('../public/playground/' + file, import.meta.url))
const scenario = JSON.parse(read('scenario.json'))
const events = read('events.jsonl').toString().trim().split('\n').map(line => JSON.parse(line))
const [open, add, submit, check] = scenario.steps
assert.equal(open.verb, 'goto')
assert.equal(new URL(open.value.literal).pathname, '/shop.html')
assert.deepEqual([add.on, submit.on], [
  { role: 'button', name: 'Add to cart' },
  { role: 'button', name: 'Checkout' },
])
assert.equal(check.claim.predicate, 'isVisible')
assert.deepEqual(check.claim.subject.element, { role: 'status', name: 'Order confirmed' })
assert.deepEqual(events.filter(e => e.status !== 'running').map(e => [e.id, e.status]),
  scenario.steps.map(step => [step.id, 'pass']))
assert.equal(read('confirmed.png').readUInt32BE(), 0x89504e47)

for (const [step, variant] of [['cart', 'rename'], ['order', 'broken']]) {
  const before = read(step + '-original.png')
  const after = read(step + '-' + variant + '.png')
  assert.deepEqual(before.subarray(16, 24), after.subarray(16, 24), 'Screenshot sizes must match')
  assert.ok(!before.equals(after), 'The comparison must show a change')
}
