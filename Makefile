.PHONY: check lint exercises template claims docs taught app

# Every shell file in the repo: the runner, the test scripts, the finished scripts, the
# template, and each exercise's stub, reference answer and tests.
SCRIPTS := run-tests.sh learn.sh $(wildcard test/*.sh bin/*.sh templates/*.sh exercises/*/*.sh)

# What CI runs. "make -j 4 check" runs the parts at the same time.
check: lint exercises template claims docs taught app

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

# What the lessons say about Bash and the tools, tried for real on this machine.
claims:
	./test/claims.sh

# Links, headings, test counts, and the syntax of every example in the lessons.
docs:
	./test/check-docs.sh

# Everything a reference answer uses must be in that lesson or an earlier one.
taught:
	./test/check-taught.sh

# The terminal version of the course, learn.sh.
app:
	./test/learn-test.sh
