This repository uses a GitHub Actions workflow to automatically compile the Typst document and deploy the PDF to GitHub Pages.

To enable this on your own fork or repository, you must update your GitHub Pages settings:

1. Navigate to your repository on GitHub.
2. Click on the **Settings** tab.
3. In the left sidebar, click on **Pages**.
4. Under **Build and deployment**, change the **Source** dropdown to **GitHub Actions**.

Once configured, pushing to the `master` branch will automatically trigger the build and update your deployed document.
