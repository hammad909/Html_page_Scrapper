from pydantic import BaseModel, HttpUrl

class FetchRequest(BaseModel):
    url: HttpUrl
       
class ConvertRequest(BaseModel):
    file: str

class ConvertRequest(BaseModel):
    filename: str

class UrlRequest(BaseModel):
    url: str