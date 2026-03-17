import os
import time
import random
import requests
from urllib.parse import urlparse
from fastapi import HTTPException
from bs4 import BeautifulSoup

HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/120.0 Safari/537.36"
    ),
    "Accept-Language": "en-US,en;q=0.9"
}

SAVE_DIR = "saved_html"
os.makedirs(SAVE_DIR, exist_ok=True)

session = requests.Session()
session.headers.update(HEADERS)


def _generate_filename(domain: str) -> str:
    base = domain.replace(".", "_")
    counter = 1
    while True:
        filename = f"{base}_{counter}.html"
        filepath = os.path.join(SAVE_DIR, filename)
        if not os.path.exists(filepath):
            return filepath
        counter += 1


def _polite_delay():
    """Random delay to avoid hammering servers"""
    time.sleep(random.uniform(2, 5))


def fetch_and_save_text(url: str) -> str:
    try:
        retries = 3
        for attempt in range(retries):
            try:
                response = session.get(url, timeout=15)

                if response.status_code == 200:
                    break

                if response.status_code in (429, 503):
                    _polite_delay()
                    continue

                raise HTTPException(
                    status_code=400,
                    detail=f"Request failed with status {response.status_code}"
                )

            except requests.exceptions.RequestException:
                if attempt == retries - 1:
                    raise
                _polite_delay()

        soup = BeautifulSoup(response.text, "html.parser")

        for tag in soup(["script", "style", "noscript"]):
            tag.decompose()

        text_content = soup.get_text(separator="\n", strip=True)

        html_content = f"""
        <html>
            <head>
                <meta charset="utf-8">
                <title>Extracted Text</title>
            </head>
            <body>
                <pre style="font-family:Arial; font-size:14px; line-height:1.5;">
{text_content}
                </pre>
            </body>
        </html>
        """

        domain = urlparse(url).netloc
        filepath = _generate_filename(domain)

        with open(filepath, "w", encoding="utf-8") as f:
            f.write(html_content)

        _polite_delay()
        return filepath

    except requests.exceptions.RequestException as e:
        raise HTTPException(status_code=500, detail=str(e))
