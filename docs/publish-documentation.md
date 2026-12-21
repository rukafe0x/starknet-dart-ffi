# Preview and publish the documentation

The site combines public Markdown guides with Dart API HTML. MkDocs reads the selected guides in `docs/`, including the existing contributor guide in MDX, and publishes the topic pages from `website/`. The allowlist in `tool/docs/include_guides.py` keeps task, handoff, and planning files in the repository. The hook embeds runnable Dart files from `examples/dart_cli/bin/examples/` and builds the License page from the root `LICENSE`. The [Documentation Pages workflow](../.github/workflows/docs-pages.yml) builds the guides and API reference together.

## Preview locally

Use Python 3.10 or later. From the repository root on Windows PowerShell:

```powershell
python -m venv .venv-docs
.\.venv-docs\Scripts\python.exe -m pip install -r tool/docs/requirements.txt
.\.venv-docs\Scripts\python.exe -m mkdocs serve
```

On WSL or Linux:

```bash
python3 -m venv .venv-docs
.venv-docs/bin/python -m pip install -r tool/docs/requirements.txt
.venv-docs/bin/python -m mkdocs serve
```

Open the preview URL printed by MkDocs. It serves the guides with live reload, including edits to the imported pages in `docs/`. To preview the API reference as well, build the complete site below.

## Check the published output locally

Build the guides with `python -m mkdocs build --strict` using the virtual environment's Python. With the workspace's pinned Flutter and Dart available, run these commands from the repository root:

```sh
flutter pub get --enforce-lockfile
cd packages/starknet
dart doc --output=../../site/api .
cd ../..
python -m http.server 8000 --bind 127.0.0.1 --directory site
```

Open `http://127.0.0.1:8000/` for the guides and `http://127.0.0.1:8000/api/` for the reference. Build the guides before generating the API because MkDocs clears `site/` when it builds.

## Enable GitHub Pages after pushing to main

1. Confirm the changes and `.github/workflows/docs-pages.yml` are on the repository's `main` branch.
2. On GitHub, open **Settings → Pages**. Under **Build and deployment → Source**, select **GitHub Actions**. Repository settings require the appropriate GitHub permissions.
3. Go to **Actions → Documentation Pages → Run workflow**, select **main**, and choose **Run workflow**. This also works if the first push ran before Pages was enabled.
4. Wait for the **build** and **deploy** jobs to succeed. Open the **github-pages** deployment URL. The expected address is [rukafe0x.github.io/starknet-dart-ffi](https://rukafe0x.github.io/starknet-dart-ffi/).

Later pushes to `main` publish automatically. Pull requests build the site without deploying it. There is no `gh-pages` branch to maintain. See [GitHub's publishing-source guide](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site).

