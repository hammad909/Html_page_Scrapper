Got it! I can help you write a **professional, clean README** tailored exactly to your project, based on what you implemented. Here’s a full structure you can copy into your GitHub repo, with headings and placeholders for screenshots.

---

# HTML Data Scraper App

A Flutter-based web scraping application that allows users to browse websites and extract content in multiple formats (full HTML, text-only, images). The app includes **Firebase Authentication**, a **FastAPI backend** for HTML conversion, and supports **secure storage of extracted files**, including encrypted private files using AES-256.

---

## Features

* **Secure User Authentication**

  * Firebase Authentication for login and account management.
* **Web Browsing & Extraction**

  * Browse websites using an integrated WebView.
  * Extract web content in multiple modes:

    * Full Page HTML
    * Text Only
    * Images Only
* **File Conversion**

  * FastAPI backend converts HTML content to:

    * PDF
    * DOCX
* **Private & Public File Storage**

  * Save extracted content as:

    * Public files (normal)
    * Private files (AES-256 encrypted)

---

## Screenshots
<img src="https://github.com/user-attachments/assets/07dcdbe5-c03c-473a-84df-c137cda3d4e5" alt="ds image 1" style="width:50%;"/>
<img src="https://github.com/user-attachments/assets/4c687092-226c-44bc-b354-5c462e2821f7" alt="ds image 1" style="width:50%;"/>
<img src="https://github.com/user-attachments/assets/f9f8918d-b0e0-4dcc-8374-d9c0556ab28e" alt="ds image 1" style="width:50%;"/>
<img src="https://github.com/user-attachments/assets/70d021cf-3fa8-4ae4-a141-fd8389b080c0" alt="ds image 1" style="width:50%;"/>
<img src="https://github.com/user-attachments/assets/fdfcc78e-2067-40a8-b455-7d4b4a66cac9" alt="ds image 1" style="width:50%;"/>

---

## Installation

1. Clone the repository:

```bash
git clone https://github.com/yourusername/Html_page_Scrapper.git
cd Html_page_Scrapper
```

2. Install Flutter dependencies:

```bash
flutter pub get
```

3. Add Firebase configuration:

   * Place `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) in the respective platform folders.
   * **Do not commit these files to GitHub**.

4. Configure backend:

   * Place your `service-account.json` on the FastAPI server.
   * Update environment variables if needed.

5. Run the app:

```bash
flutter run
```

---

## Usage

1. **Login** with Firebase Authentication.

2. Enter a URL in the search bar and browse websites within the app.

3. Select the **extraction mode**: Full Page, Text Only, or Images Only.

4. Press **Extract** to fetch the content.

5. Choose to save the file:

   * Normal (public)
   * Private (AES-256 encrypted)

6. View converted PDF or DOCX files in the result screen.

---

## Backend (FastAPI)

* Receives URL and extraction mode from the Flutter app.
* Processes the HTML content.
* Converts HTML to **PDF** or **DOCX** using a converter.
* Handles **private file encryption** using AES-256.

---

## Security

* Firebase Authentication ensures secure user login.
* AES-256 encryption protects private files.
* **Sensitive keys (`service-account.json`) are never committed** to GitHub.

---

## Tech Stack

* **Frontend:** Flutter, WebView
* **Backend:** FastAPI (Python)
* **Database / Auth:** Firebase Authentication
* **File Conversion:** PDF & DOCX from HTML
* **Encryption:** AES-256 for private files

---

## Future Improvements

* Multi-page extraction for websites with pagination.
* Support for additional file formats (e.g., CSV, TXT).
* Cloud storage integration for private files.

---

