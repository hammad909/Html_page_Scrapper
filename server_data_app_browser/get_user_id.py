from fastapi import HTTPException, Header, Depends
from firebase_admin import auth
import firebase_admin


async def get_user_uid(authorization: str = Header(None)):
    if not authorization or not authorization.startswith("Bearer "):
        print("DEBUG: Authorization header missing or doesn't start with 'Bearer '", flush=True)
        raise HTTPException(
            status_code=401, detail="Unauthorized: Missing Token")

    token = authorization.split("Bearer ")[1]

    try:
        decoded_token = auth.verify_id_token(token)

        uid = decoded_token['uid']
        print(f"DEBUG: Successfully verified user: {uid}", flush=True)
        return uid

    except Exception as e:
        print(f"DEBUG: Firebase Token Verification Failed: {e}", flush=True)
        raise HTTPException(
            status_code=401, detail=f"Invalid Firebase Token: {str(e)}")
