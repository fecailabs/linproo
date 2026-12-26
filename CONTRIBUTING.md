# Contributing

Open an issue to discuss significant changes before sending a pull request.

## Checks

Run these from the repository root:

```bash
find bin lib tests -name "*.sh" -print0 | xargs -0 shellcheck -x
bash tests/runtests.sh
```

## Scope

linproo is for authorised security testing and research.
