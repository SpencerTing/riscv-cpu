#!/bin/bash
# Regression test: runs every testbench and reports PASS / FAIL for each.
# Usage (from the repository root):  ./run_tests.sh

mkdir -p build
fail=0

run() {
    name=$1; expect=$2; shift 2
    if ! iverilog -o build/$name.vvp "$@" 2> build/$name.compile.log; then
        echo "FAIL  $name  (compile error, see build/$name.compile.log)"
        fail=1; return
    fi
    out=$(vvp build/$name.vvp 2>&1)
    if echo "$out" | grep -q "$expect" && ! echo "$out" | grep -q "FAIL"; then
        echo "PASS  $name"
    else
        echo "FAIL  $name"
        echo "$out" | grep -v "WARNING" | sed 's/^/      /'
        fail=1
    fi
}

# Unit tests: one module each
run alu      "ALL TESTS PASSED"     rtl/alu.v      tb/alu_tb.v
run regfile  "ALL TESTS PASSED"     rtl/regfile.v  tb/regfile_tb.v
run immgen   "ALL TESTS PASSED"     rtl/immgen.v   tb/immgen_tb.v
run decoder  "ALL TESTS PASSED"     rtl/decoder.v  tb/decoder_tb.v
run mem      "ALL DATA MEMORY TESTS PASSED"  rtl/imem.v rtl/dmem.v tb/mem_tb.v

# System tests: the full CPU running programs
run cpu      "ALL TESTS PASSED"     rtl/*.v tb/cpu_tb.v
run hello    "^Hi"                  rtl/*.v tb/hello_tb.v

echo
if [ $fail -eq 0 ]; then echo "ALL TESTBENCHES PASSED"; else echo "SOME TESTBENCHES FAILED"; fi
exit $fail