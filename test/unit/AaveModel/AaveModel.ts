import { initialBehavior } from "./initialize.behavior"
import { setUpBehavior } from "./setup.behavior"

export function unitTestAaveModel(): void {
    describe("AaveModel", function() {
        initialBehavior()
        setUpBehavior()
    })
}
