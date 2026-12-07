const waypoints = ["r", "o", "y", "g", "b", "v"]
const startIdx = 0

function findFarthestInProgram(initialIdx, currIdx, program, targetIdx) {
    const idx = program.indexOf(waypoints[currIdx], targetIdx)
    if (idx >= 0) {
        return idx
    }

    let nextIdx = currIdx - 1
    if (currIdx === 0) {
        nextIdx = waypoints.length - 1
    }

    if (nextIdx === initialIdx) {
        return -1
    }

    return findFarthestInProgram(initialIdx, nextIdx, program, targetIdx)
}

function optimizeProgram(program) {
    const { program: optimizedProgram } = program.keys().reduce(({ program, currIdx }, targetIdx) => {
        const copy = [...program]
        const farthestIdx = findFarthestInProgram(currIdx, currIdx, copy, targetIdx)

        const farthest = copy[farthestIdx]
        if (targetIdx !== farthestIdx) {
            copy[farthestIdx] = copy[targetIdx]
            copy[targetIdx] = farthest
        }

        return {
            program: copy,
            currIdx: waypoints.indexOf(farthest),
        }
    }, {
        program,
        currIdx: startIdx,
    })

    return optimizedProgram
}

async function main() {
    if (process.argv.length >= 3 && process.argv[2] !== "optimize") {
        throw new Error("no argument should be given, or 'optimize' should be given")
    }
    const shouldOptimize = process.argv.length >= 3 && process.argv[2] === "optimize"

    const bytes = await process.stdin
        .flatMap((chunk) => chunk.values().toArray())
        .toArray()

    const program = bytes
        .map((byte) => String.fromCharCode(byte))
        .filter((waypoint) => {
            if (waypoint !== "\n" && !waypoints.includes(waypoint)) {
                throw new Error(`invalid waypoint ${waypoint}`)
            }

            return waypoint !== "\n"
        })

    const chosenProgram = shouldOptimize ? optimizeProgram(program) : program
    const { distance } = chosenProgram.reduce(({ distance, currIdx }, waypoint) => {
        const waypointIdx = waypoints.indexOf(waypoint)

        if (waypointIdx > currIdx) {
            return {
                distance: distance + (waypointIdx - currIdx),
                currIdx: waypointIdx,
            }
        }

        return {
            distance: distance + waypointIdx + waypoints.slice(currIdx).length,
            currIdx: waypointIdx,
        }
    }, { distance: 0, currIdx: startIdx })

    console.log(distance)
}

await main()
