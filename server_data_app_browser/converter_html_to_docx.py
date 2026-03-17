from pathlib import Path
import subprocess
from pdf2docx import Converter

BASE_DIR = Path(__file__).resolve().parent

CHROME_PATH = r"C:\Program Files\Google\Chrome\Application\chrome.exe"

HTML_DIR = BASE_DIR / "saved_html"
PDF_DIR = BASE_DIR / "pdfs"
DOCX_DIR = BASE_DIR / "docx"

PDF_DIR.mkdir(exist_ok=True)
DOCX_DIR.mkdir(exist_ok=True)


def html_to_pdf(html_file: Path, pdf_file: Path):
    """Convert HTML → PDF using headless Chrome"""
    if not html_file.exists():
        raise FileNotFoundError(f"HTML file not found: {html_file}")

    try:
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
    except subprocess.CalledProcessError as e:
        raise RuntimeError(f"Chrome HTML → PDF conversion failed: {e}")


def pdf_to_docx(pdf_file: Path, docx_file: Path):
    """Convert PDF → DOCX using pdf2docx"""
    if not pdf_file.exists():
        raise FileNotFoundError(f"PDF file not found: {pdf_file}")

    try:
        cv = Converter(str(pdf_file))
        cv.convert(str(docx_file), start=0, end=None)
        cv.close()
    except Exception as e:
        raise RuntimeError(f"PDF → DOCX conversion failed: {e}")


def convert_html_to_pdf_to_docx(html_filename: str) -> Path:
    """Full pipeline: HTML → PDF → DOCX"""
    html_file = HTML_DIR / html_filename
    pdf_file = PDF_DIR / html_filename.replace(".html", ".pdf")
    docx_file = DOCX_DIR / html_filename.replace(".html", ".docx")

    # Step 1: HTML → PDF
    html_to_pdf(html_file, pdf_file)

    # Step 2: PDF → DOCX
    pdf_to_docx(pdf_file, docx_file)

    return docx_file