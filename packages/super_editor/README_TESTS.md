# Running tests

In order to run the golden tests, Docker must be installed. See docs for installing Docker Desktop:
- macOS: https://docs.docker.com/desktop/install/mac-install/
- Linux: https://docs.docker.com/desktop/install/linux-install/
- Windows: https://docs.docker.com/desktop/install/windows-install/

Activate the golden_runner with:

```console
dart pub global activate --source path ../golden_runner
```

## Run golden tests:

This package is a member of the monorepo's Pub workspace, so the Docker image must be built from
the monorepo root, which is why each command passes `--path-to-project-root=../..`.

```
# run all tests
goldens test --path-to-project-root=../..

# run a single test
goldens test --path-to-project-root=../.. --plain-name "something"

# run all tests in a directory
goldens test --path-to-project-root=../.. test_goldens/my_dir

# run a single test in a directory
goldens test --path-to-project-root=../.. --plain-name "something" test_goldens/my_dir
```

## Update golden files:

```
# update all goldens
goldens update --path-to-project-root=../..

# update all goldens in a directory
goldens update --path-to-project-root=../.. test_goldens/my_dir

# update a single golden
goldens update --path-to-project-root=../.. --plain-name "something"

# update a single golden in a directory
goldens update --path-to-project-root=../.. --plain-name "something" test_goldens/my_dir
```
