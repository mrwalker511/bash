.PHONY: check lint exercises template

# Every shell file in the track: the runner, the test helpers, the kit's scripts, the
# template, and each exercise's stub, reference answer and tests.
SCRIPTS := run-tests.sh test/lib.sh $(wildcard bin/*.sh templates/*.sh exercises/*/*.sh)

# What CI runs: lint everything, then check every reference answer and the template.
check: lint exercises template

lint:
	shellcheck -x $(SCRIPTS)

# The reference answers. Your own answer to one exercise: ./run-tests.sh 04_gate
exercises:
	./run-tests.sh --solutions

# The production template must show its help and reject a bad option.
template:
	./templates/script.sh -h >/dev/null
	./templates/script.sh -n example >/dev/null 2>&1
	! ./templates/script.sh -x >/dev/null 2>&1
	@echo "template ok"
