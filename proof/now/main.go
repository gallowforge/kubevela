// Prints the time a Go program sees, to show in the log that the clock moved.
package main

import (
	"fmt"
	"time"
)

func main() {
	fmt.Println("Go time.Now():", time.Now().UTC().Format(time.RFC3339))
}
