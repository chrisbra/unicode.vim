# Tests

Run all tests from the top directory with `make test` or

    vim -Nu NONE -i NONE -es -S test/run.vim

The exit code is non-zero if a test fails.

- `UNICODE_TEST_FILTER=completion` only runs the test files matching that pattern
- `UNICODE_TEST_DATA=/path/to/UnicodeData.txt` uses that file instead of
  `data/UnicodeData.txt`

Each `test_*.vim` file runs in its own process. All functions named `Test_*()`
are run, see `run.vim` for the available helper functions.

`data/UnicodeData.txt` is an extract of
<https://www.unicode.org/Public/UNIDATA/UnicodeData.txt>,
© Unicode, Inc., see <https://www.unicode.org/license.txt>
