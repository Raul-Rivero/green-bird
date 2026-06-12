import Foundation

let harness = Harness()

runModelSpecs(harness)
runContentSpecs(harness)
runSelectorSpecs(harness)
await runSyncSpecs(harness)
await runIntegrationSpec(harness)

exit(harness.summarize())
