from playwright.sync_api import sync_playwright
from bs4 import BeautifulSoup
from pathlib import Path
from urllib.parse import urljoin
import requests


def fetch_dynamic_images(url: str):
    """
    Loads a JS-heavy page in a real browser,
    extracts rendered HTML, downloads images.
    """

    SAVE_DIR = Path("saved_html")
    IMG_DIR = SAVE_DIR / "Images"
    SAVE_DIR.mkdir(exist_ok=True)
    IMG_DIR.mkdir(exist_ok=True)

    # 1️⃣ Render page in browser
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        page = browser.new_page()
        page.goto(url, wait_until="networkidle")
        page.wait_for_timeout(3000)  # allow lazy images to load

        html = page.content()
        browser.close()

    # Save rendered HTML
    html_file = SAVE_DIR / "rendered.html"
    html_file.write_text(html, encoding="utf-8")

    # 2️⃣ Parse rendered DOM
    soup = BeautifulSoup(html, "lxml")

    image_urls = set()

    # Extract from img, source, srcset
    for tag in soup.find_all(["img", "source"]):
        src = tag.get("src") or tag.get("data-src")
        if src:
            image_urls.add(urljoin(url, src))

        if tag.get("srcset"):
            first = tag.get("srcset").split(",")[0].split(" ")[0]
            image_urls.add(urljoin(url, first))

    # 3️⃣ Download images
    downloaded = []
    for i, img_url in enumerate(image_urls):
        try:
            r = requests.get(img_url, timeout=10)
            if r.status_code == 200:
                path = IMG_DIR / f"img_{i}.jpg"
                path.write_bytes(r.content)
                downloaded.append(str(path))
        except:
            pass

    return str(html_file), downloaded