from fastapi import Response, Depends, HTTPException
from pathlib import Path
from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
import firebase_admin
from converter_html_to_pdf import convert_html_to_pdf
from converter_html_to_docx import convert_html_to_pdf_to_docx
from fetch_images import download_images_and_create_html
from fetch_textonly import fetch_and_save_text
from get_user_id import get_user_uid
from schemas import ConvertRequest, FetchRequest, UrlRequest
from fetcher import fetch_and_save_html
from fastapi import Response, Depends
import hashlib
from Crypto.Cipher import AES
from Crypto.Util.Padding import pad
from firebase_admin import credentials, auth

cred = credentials.Certificate("service-account.json")

if not firebase_admin._apps:
    firebase_admin.initialize_app(cred)

app = FastAPI(title="HTML Fetch API")


@app.post("/fetch-html")
def fetch_html(payload: FetchRequest):
    """
    Fetches HTML and returns both the saved file path and HTML content.
    """
    filepath = Path(fetch_and_save_html(str(payload.url)))

    with open(filepath, "r", encoding="utf-8") as f:
        html_content = f.read()

    return {
        "message": "HTML fetched and saved successfully",
        "saved_file": filepath.name,
        "html_content": html_content,
    }


@app.post("/convert-to-pdf")
def convert_to_pdf(req: ConvertRequest):
    try:
        pdf_path = convert_html_to_pdf(req.filename)

        return FileResponse(
            path=pdf_path,
            media_type="application/pdf",
            filename=pdf_path.name,
        )

    except FileNotFoundError:
        raise HTTPException(status_code=404, detail="HTML file not found")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/convert-docx")
def convert_docx(payload: ConvertRequest):
    try:
        docx_path = convert_html_to_pdf_to_docx(payload.filename)
    except FileNotFoundError:
        raise HTTPException(status_code=404, detail="HTML file not found")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

    return FileResponse(
        path=docx_path,
        media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        filename=docx_path.name,
    )


@app.post("/fetch-text-html")
def fetch_text_html(payload: FetchRequest):
    """
    Fetch plain text from a URL, wrap it in HTML, save it as a numbered HTML file,
    and return the saved file name and content.
    """
    try:
        filepath = Path(fetch_and_save_text(str(payload.url)))

        with open(filepath, "r", encoding="utf-8") as f:
            html_content = f.read()

        return {
            "message": "Text extracted and saved as HTML successfully",
            "saved_file": filepath.name,
            "html_content": html_content,
        }

    except HTTPException as e:
        raise e
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/extract-images")
def extract_images_route(data: UrlRequest):
    try:
        # Get the path of the saved file and the content
        saved_path, html_body = download_images_and_create_html(data.url)

        return {
            "message": "Images extracted and saved as HTML successfully",
            "saved_file": saved_path.name,  # This returns "google_com_1.html"
            "html_content": html_body,     # This lets Flutter display them immediately
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/convert-private")
async def convert_private(request: dict, uid: str = Depends(get_user_uid)):
    filename = request.get("filename")
    file_type = request.get("type")
    generated_file_path = None

    try:
        if file_type == "pdf":
            generated_file_path = convert_html_to_pdf(filename)
        elif file_type == "docx":
            generated_file_path = convert_html_to_pdf_to_docx(filename)
        else:
            raise HTTPException(status_code=400, detail="Invalid file type")

        if not generated_file_path or not Path(generated_file_path).exists():
            raise HTTPException(
                status_code=500, detail="File generation failed on server")

        with open(generated_file_path, "rb") as f:
            raw_bytes = f.read()

        key = hashlib.sha256(uid.encode()).digest()
        cipher = AES.new(key, AES.MODE_CBC)

        final_payload = cipher.iv + \
            cipher.encrypt(pad(raw_bytes, AES.block_size))

        return Response(
            content=final_payload,
            media_type="application/octet-stream"
        )

    except Exception as e:
        print(f"Conversion Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

    finally:
        if generated_file_path:
            file_ptr = Path(generated_file_path)
            if file_ptr.exists():
                try:
                    file_ptr.unlink()
                    print(f"Cleaned up temp file: {file_ptr.name}")
                except Exception as e:
                    print(f"Cleanup failed: {e}")
