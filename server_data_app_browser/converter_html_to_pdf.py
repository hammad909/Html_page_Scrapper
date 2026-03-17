from pathlib import Path
import subprocess

BASE_DIR = Path(__file__).resolve().parent

CHROME_PATH = r"C:\Program Files\Google\Chrome\Application\chrome.exe"

HTML_DIR = BASE_DIR / "saved_html"
PDF_DIR = BASE_DIR / "pdfs"

HTML_DIR.mkdir(exist_ok=True)
PDF_DIR.mkdir(exist_ok=True)


def convert_html_to_pdf(html_filename: str) -> Path:
    html_file = HTML_DIR / html_filename
    pdf_file = PDF_DIR / html_filename.replace(".html", ".pdf")

    if not html_file.exists():
        raise FileNotFoundError(f"HTML file not found: {html_file}")

    subprocess.run(
        [
            CHROME_PATH,
            "--headless",
            "--disable-gpu",
            "--no-sandbox",
            f"--print-to-pdf={pdf_file}",
            html_file.resolve().as_uri(),
        ],
        check=True,
    )

    return pdf_file
