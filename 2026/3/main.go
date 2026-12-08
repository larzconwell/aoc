package main

import (
	"bufio"
	"errors"
	"fmt"
	"os"
)

func main() {
	count, err := run()
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	fmt.Println("found", count, "squares")
}

func run() (int, error) {
	num := -1
	grid := make([][]bool, 0, 5*5)
	topLefts := make([][]int, 0, 5)

	scanner := bufio.NewScanner(os.Stdin)
	for scanner.Scan() {
		line := scanner.Bytes()
		cols := make([]bool, len(line))

		if num == -1 {
			num = len(cols)
		} else if len(cols) != num {
			return 0, errors.New("grid is invalid, must be a square")
		}

		grid = append(grid, cols)
		row := len(grid) - 1

		// Find top left trees, top left being any tree that is not
		// in the last column or the last row as those are impossible
		// to have top/bottom right trees that fit in the grid.
		for col, char := range line {
			tree := char == '#'
			onRightBottom := row == num-1 || col == num-1

			cols[col] = tree

			if tree && !onRightBottom {
				topLefts = append(topLefts, []int{row, col})
			}
		}
	}

	err := scanner.Err()
	if err != nil {
		return 0, err
	}

	if len(grid) != num {
		return 0, errors.New("grid is invalid, must be a square")
	}

	var count int
	for _, topLeft := range topLefts {
		// Candidates top right can exist to the right of the top left column
		// on the top left row or rows below it.
		//
		// From there the drop and drift are calculated between the top left
		// and right to determine where the bottom left and right would exist
		// assuming it must be a square.
		for row, cols := range grid[topLeft[0]:] {
			for col, tree := range cols[topLeft[1]+1:] {
				if !tree {
					continue
				}

				topRight := []int{topLeft[0] + row, topLeft[1] + 1 + col}
				drop := topRight[0] - topLeft[0]
				drift := topRight[1] - topLeft[1]

				bottomLeft := []int{topLeft[0] + drift, topLeft[1] - drop}
				bottomRight := []int{topRight[0] + drift, topRight[1] - drop}

				if bottomLeft[0] >= num || bottomRight[0] >= num || bottomLeft[1] < 0 || bottomRight[1] < 0 {
					continue
				}

				if !grid[bottomLeft[0]][bottomLeft[1]] || !grid[bottomRight[0]][bottomRight[1]] {
					continue
				}

				fmt.Printf(
					"found square: top left -> %d,%d; top right -> %d,%d; bottom left -> %d,%d; top left -> %d,%d;\n",
					topLeft[0],
					topLeft[1],
					topRight[0],
					topRight[1],
					bottomLeft[0],
					bottomLeft[1],
					bottomRight[0],
					bottomRight[1],
				)
				count++
			}
		}
	}

	return count, nil
}
