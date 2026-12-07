package main

import (
	"bufio"
	"cmp"
	"errors"
	"fmt"
	"os"
	"slices"
	"strconv"
)

type ID int

func main() {
	num := 3
	ids, err := run(num)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	leastCommon := ids[:num]
	leastCommonAnswer := leastCommon[0]
	for _, id := range leastCommon[1:] {
		leastCommonAnswer *= id
	}

	mostCommon := ids[len(ids)-num:]
	mostCommonAnswer := mostCommon[0]
	for _, id := range mostCommon[1:] {
		mostCommonAnswer *= id
	}

	fmt.Println("least common", leastCommon, "answer", leastCommonAnswer)
	fmt.Println("most common", mostCommon, "answer", mostCommonAnswer)
}

func run(num int) ([]ID, error) {
	counts := make(map[ID]int, num*3)
	scanner := bufio.NewScanner(os.Stdin)

	for scanner.Scan() {
		line := scanner.Text()
		if line == "" {
			continue
		}

		idStr, err := strconv.Atoi(line)
		if err != nil {
			return nil, err
		}
		id := ID(idStr)

		counts[id]++
	}

	err := scanner.Err()
	if err != nil {
		return nil, err
	}

	var idx int
	ids := make([]ID, len(counts))
	for id := range counts {
		ids[idx] = id
		idx++
	}

	if len(ids) < num {
		return nil, errors.New("not enough ids read to reach num")
	}

	slices.SortStableFunc(ids, func(a, b ID) int {
		return cmp.Compare(counts[a], counts[b])
	})

	return ids, nil
}
