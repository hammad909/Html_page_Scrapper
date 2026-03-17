import os
import time
import requests
from urllib.parse import urlparse
from fastapi import HTTPException

HEADERS = {
    "User-Agent": "GoldRateBot/1.0 (contact: admin@example.com)"
}

SAVE_DIR = "saved_html"
os.makedirs(SAVE_DIR, exist_ok=True)

def fetch_and_save_html(url: str) -> str:
    """
    Fetch HTML from a URL and save it to the saved_html directory.
    Returns the file path.
    """
    try:
        response = requests.get(url, headers=HEADERS, timeout=10)
        if response.status_code != 200:
            raise HTTPException(
                status_code=400,
                detail=f"Request failed with status {response.status_code}"
            )

        # Create a safe filename from the domain
        domain = urlparse(url).netloc.replace(".", "_")
        filepath = os.path.join(SAVE_DIR, f"{domain}.html")

        with open(filepath, "w", encoding="utf-8") as f:
            f.write(response.text)

        time.sleep(2) 
        return filepath

    except requests.exceptions.RequestException as e:
        raise HTTPException(status_code=500, detail=str(e))
