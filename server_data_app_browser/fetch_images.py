import os
import requests
import base64
import io
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor, as_completed
from urllib.parse import urlparse
from selenium import webdriver
from selenium.webdriver.chrome.service import Service
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from webdriver_manager.chrome import ChromeDriverManager

from svglib.svglib import svg2rlg
from reportlab.graphics import renderPM


def download_images_and_create_html(url: str):
    base_dir = "Images"
    html_dir = "saved_html"
    os.makedirs(base_dir, exist_ok=True)
    os.makedirs(html_dir, exist_ok=True)

    domain = urlparse(url).netloc.replace(".", "_") or "extracted_site"
    save_dir = os.path.join(base_dir, domain)
    os.makedirs(save_dir, exist_ok=True)

    chrome_options = Options()
    chrome_options.add_argument("--headless=new")
    chrome_options.add_argument(
        "user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")

    driver = webdriver.Chrome(service=Service(
        ChromeDriverManager().install()), options=chrome_options)

    image_urls = []
    try:
        driver.get(url)
        WebDriverWait(driver, 10).until(
            EC.presence_of_element_located((By.TAG_NAME, "img")))

        elements = driver.find_elements(By.TAG_NAME, "img")
        for el in elements:
            src = el.get_attribute("data-src") or el.get_attribute("src")
            if src and src.startswith("http"):
                image_urls.append(src)
    finally:
        driver.quit()

    session = requests.Session()
    session.headers.update({"User-Agent": "Mozilla/5.0"})
    img_tags = []

    def fetch_and_process(img_url, index):
        try:
            r = session.get(img_url, timeout=10)
            if r.status_code != 200:
                return None

            content_type = r.headers.get('Content-Type', '').lower()
            is_svg = ".svg" in img_url.lower() or "image/svg" in content_type

            final_content = r.content
            ext = "png"

            if is_svg:
                try:
                    drawing = svg2rlg(io.BytesIO(r.content))
                    png_bytes_io = io.BytesIO()
                    renderPM.drawToFile(drawing, png_bytes_io, fmt="PNG")
                    final_content = png_bytes_io.getvalue()
                    ext = "png"
                except Exception as e:
                    print(f"SVG Conversion failed for {img_url}: {e}")
                    return None
            else:
                if "jpg" in content_type or "jpeg" in content_type:
                    ext = "jpeg"
                elif "png" in content_type:
                    ext = "png"
                else:
                    ext = "jpg"

            name = f"image_{index}.{ext}"
            path = os.path.join(save_dir, name)
            with open(path, "wb") as f:
                f.write(final_content)

            b64_data = base64.b64encode(final_content).decode('utf-8')
            return f'<img src="data:image/{ext};base64,{b64_data}" style="width:100%; margin-bottom:15px; border-radius:8px;">'

        except Exception as e:
            print(f"Error processing {img_url}: {e}")
            return None

    with ThreadPoolExecutor(max_workers=8) as pool:
        futures = [pool.submit(fetch_and_process, u, i)
                   for i, u in enumerate(image_urls)]
        for f in as_completed(futures):
            tag = f.result()
            if tag:
                img_tags.append(tag)

    html_content = f"""
    <!DOCTYPE html>
    <html>
    <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
    </head>
    <body style="background-color: white; padding: 15px; font-family: sans-serif;">
        <h2 style="color: #333; text-align: center;">Extracted Images: {domain}</h2>
        <hr style="border: 0.5px solid #eee; margin-bottom: 20px;">
        {"".join(img_tags)}
    </body>
    </html>
    """

    base_filename = f"{domain}.html"
    filepath = Path(html_dir) / base_filename
    counter = 1
    while filepath.exists():
        filepath = Path(html_dir) / f"{domain}_{counter}.html"
        counter += 1

    with open(filepath, "w", encoding="utf-8") as f:
        f.write(html_content)

    return filepath, html_content
