import requests
import os
import sys
import json
import time
import urllib.parse
import base64
import hashlib
import urllib3
from datetime import datetime
from Crypto.Cipher import AES
from Crypto.Util.Padding import pad, unpad

urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

try:
    import MajoRLogin_pb2 as mLpB
    import MajorLoginRes_pb2 as mLrPb
except ImportError:
    print("\n\033[91m [!] Error: Protobuf files (MajoRLogin_pb2.py, MajorLoginRes_pb2.py) not found in directory!\033[0m")
    sys.exit()


class Colors:
    HEADER = '\033[95m'
    BLUE = '\033[94m'
    CYAN = '\033[96m'
    GREEN = '\033[92m'
    YELLOW = '\033[93m'
    RED = '\033[91m'
    MAGENTA = '\033[95m'
    WHITE = '\033[97m'
    BOLD = '\033[1m'
    DIM = '\033[2m'
    END = '\033[0m'


def clear_screen():
    os.system('cls' if os.name == 'nt' else 'clear')

def draw_header(subtitle=""):
    clear_screen()
    
    spidey_logo = f"""{Colors.CYAN}
     ██ ██   ██ ███████ 
     ██  ██ ██  ██      
     ██   ███   █████   
██   ██  ██ ██  ██      
 █████  ██   ██ ███████ 
                        
                         {Colors.END}"""
    print(spidey_logo)
    
    print(f"{Colors.MAGENTA}●{'═' * 15} {Colors.WHITE}{Colors.BOLD}JXE BIND TOOL {Colors.END}{Colors.MAGENTA}{'═' * 15}●{Colors.END}\n")
    
    print(f" {Colors.GREEN}⊛ DEVELOPER : {Colors.WHITE} @Itz_Jahid_X{Colors.END}")
    print(f" {Colors.GREEN}⊛ STATUS    : {Colors.WHITE}SAFE & SECURE{Colors.END}")
    
    print(f"\n{Colors.MAGENTA}●{'═' * 48}●{Colors.END}\n")
    
    if subtitle:
        print(f" {Colors.CYAN}CURRENT OPTION : {Colors.WHITE}{subtitle}{Colors.END}")
        print(f"\n{Colors.MAGENTA}●{'═' * 48}●{Colors.END}\n")

def input_prompt(msg):
    return input(f"{Colors.CYAN}» {Colors.WHITE}{msg} : {Colors.END}").strip()

def print_step(current, total, msg):
    print(f"\n {Colors.MAGENTA}⊛ {Colors.CYAN}[{current}/{total}]{Colors.END} {Colors.WHITE}{msg}{Colors.END}")

def print_success(msg):
    print(f" {Colors.GREEN}⊛ {msg}{Colors.END}")

def print_error(msg):
    print(f" {Colors.RED}⊛ {msg}{Colors.END}")

def print_info(msg):
    print(f" {Colors.CYAN}⊛ {msg}{Colors.END}")

def wait_for_enter():
    print(f"\n{Colors.MAGENTA}●{'═' * 48}●{Colors.END}\n")
    input(f"{Colors.CYAN}» {Colors.WHITE}Press Enter to return to menu : {Colors.END}")
    print(Colors.END, end="")


def format_response(response_text, title="API Response"):
    try:
        parsed = json.loads(response_text)
        result_code = parsed.get("result")
        
        if result_code == 0:
            print_success(f"{title}: SUCCESS")
        elif result_code is not None:
            error_msg = parsed.get("error", "Unknown error")
            print_error(f"{title}: FAILED (Code: {result_code} | {error_msg})")
        else:
            print_info(f"{title}: Completed (No standard result code)")
            
    except Exception:
        if '"result": 0' in response_text.replace(" ", ""):
            print_success(f"{title}: SUCCESS")
        else:
            print_error(f"{title}: Unrecognized response format")


def convert_seconds(s):
    d, h = divmod(s, 86400)
    h, m = divmod(h, 3600)
    m, s = divmod(m, 60)
    return f"{d} Day {h} Hour {m} Min {s} Sec"


PLATFORM_MAP = {
    1: "Garena", 3: "Facebook", 4: "Guest", 5: "VK", 
    6: "Huawei", 7: "Apple", 8: "Google", 10: "GameCenter / Line", 
    11: "X (Twitter)", 13: "Apple ID", 28: "Line", 35: "TikTok"
}

def check_bind_info(access_token=None, show_raw=False):
    if not access_token:
        access_token = input_prompt("Enter Access Token")
    
    print_info("Fetching account bind information from Garena...\n")
    

    try:
        player_url = f"https://api-otrss.garena.com/support/callback/?access_token={access_token}"
        player_headers = {
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/115.0.0.0 Safari/537.36"
        }

        p_res = requests.get(player_url, headers=player_headers, timeout=15, allow_redirects=True)
        
        parsed_url = urllib.parse.urlparse(p_res.url)
        query_params = urllib.parse.parse_qs(parsed_url.query)
        
        uid = query_params.get("account_id", ["Unknown"])[0]
        nickname = query_params.get("nickname", ["Unknown"])[0]
        region = query_params.get("region", ["Unknown"])[0]
        
        print(f"  {Colors.GREEN}{Colors.BOLD}≡ Player Information{Colors.END}")
        print(f"    {Colors.CYAN}● UID:{Colors.END}       {Colors.WHITE}{uid}{Colors.END}")
        print(f"    {Colors.YELLOW}● Nickname:{Colors.END}  {Colors.WHITE}{nickname}{Colors.END}")
        print(f"    {Colors.MAGENTA}● Region:{Colors.END}    {Colors.WHITE}{region}{Colors.END}\n")
        
    except Exception as e:
        print_error(f"Failed to fetch player details: {str(e)}\n")


    url = "https://100067.connect.garena.com/game/account_security/bind:get_bind_info"
    payload = {'app_id': "100067", 'access_token': access_token}
    headers = {
        'User-Agent': "GarenaMSDK/4.0.19P9(Redmi Note 5 ;Android 9;en;US;)",
        'Connection': "Keep-Alive",
        'Accept-Encoding': "gzip"
    }
    
    try:
        response = requests.get(url, params=payload, headers=headers, timeout=15)
        
        print(f"  {Colors.GREEN}{Colors.BOLD}≡ Bind Information{Colors.END}")
        
        if response.status_code == 200:
            data = response.json()
            
            email = data.get("email", "")
            email_to_be = data.get("email_to_be", "")
            countdown = data.get("request_exec_countdown", 0)
            
            countdown_human = convert_seconds(countdown)
            result_code = data.get("result", -1)
            
            print(f"    {Colors.CYAN}● Current Email:{Colors.END}  {Colors.WHITE}{email if email else 'None'}{Colors.END}")
            print(f"    {Colors.YELLOW}● Pending Email:{Colors.END}  {Colors.WHITE}{email_to_be if email_to_be else 'None'}{Colors.END}")
            if email_to_be:
                print(f"    {Colors.MAGENTA}● Countdown:{Colors.END}      {Colors.WHITE}{countdown_human}{Colors.END}")
            if result_code == 0:
                print(f"    {Colors.GREEN}● Result:{Colors.END}         {Colors.GREEN}✓ SUCCESS{Colors.END}")
            else:
                print(f"    {Colors.RED}● Result:{Colors.END}         {Colors.RED}✗ FAILED (Code: {result_code}){Colors.END}")

            summary = ""
            if email == "" and email_to_be != "":
                summary = f"Pending email confirmation: {email_to_be} - Confirms in: {countdown_human}"
            elif email != "" and email_to_be == "":
                summary = f"Email confirmed: {email}"
            elif email == "" and email_to_be == "":
                summary = "No recovery email set"
                
            if summary:
                print(f"\n    {Colors.BLUE}● Summary:{Colors.END} {Colors.WHITE}{summary}{Colors.END}")

            if show_raw:
                print(f"\n    {Colors.DIM}Raw Response: {json.dumps(data)}{Colors.END}")
                
        else:
            print_error(f"API Error (Status {response.status_code}): {response.text[:100]}")
            
    except Exception as e:
        print_error(f"Failed to fetch info: {str(e)}")


def bind_email():
    draw_header("BIND EMAIL")
    
    access_token = input_prompt("Enter Access Token")
    print("")
    check_bind_info(access_token, show_raw=False)
    print("")
    email = input_prompt("Enter Email to bind")
    
    headers = {
        "User-Agent": "GarenaMSDK/4.0.30",
        "Content-Type": "application/x-www-form-urlencoded",
        "Accept": "application/json"
    }

    print_step(1, 3, f"Sending OTP to {email}...")
    send_otp_url = "https://100067.connect.garena.com/game/account_security/bind:send_otp"
    send_otp_data = {
        "email": email,
        "locale": "en_PK",
        "region": "PK",
        "app_id": "100067",
        "access_token": access_token
    }
    resp_send = requests.post(send_otp_url, headers=headers, data=send_otp_data)
    format_response(resp_send.text, "Send OTP")

    otp = input_prompt("Enter OTP received in email")

    print_step(2, 3, "Verifying OTP securely...")
    verify_url = "https://100067.connect.garena.com/game/account_security/bind:verify_otp"
    verify_data = {
        "app_id": "100067",
        "access_token": access_token,
        "email": email,
        "code": otp,
        "otp": otp,
        "type": "1"
    }
    resp_verify = requests.post(verify_url, headers=headers, data=verify_data)
    format_response(resp_verify.text, "Verify OTP")

    verifier_token = ""
    try:
        verifier_token = resp_verify.json().get("verifier_token", "")
    except: pass

    if not verifier_token:
        print_error("Could not automatically extract verifier_token.")
        verifier_token = input_prompt("Please enter the verifier_token manually")
    else:
        print_success("Verifier Token extracted successfully!")

    security_code = input_prompt("Set 6-digits security code")

    print_step(3, 3, "Creating bind request...")
    bind_url = "https://100067.connect.garena.com/game/account_security/bind:create_bind_request"
    bind_data = {
        "email": email,
        "app_id": "100067",
        "access_token": access_token,
        "verifier_token": verifier_token,
        "secondary_password": security_code
    }
    resp_bind = requests.post(bind_url, headers=headers, data=bind_data)
    format_response(resp_bind.text, "Final Bind Request")

    wait_for_enter()


def change_bind_email():
    draw_header("CHANGE BIND EMAIL")
    
    print(f" {Colors.CYAN}CHOOSE CHANGE METHOD:{Colors.END}")
    print(f" {Colors.MAGENTA}⊛ [{Colors.WHITE}1{Colors.MAGENTA}] {Colors.WHITE}CHANGE VIA OTP{Colors.END}")
    print(f" {Colors.MAGENTA}⊛ [{Colors.WHITE}2{Colors.MAGENTA}] {Colors.WHITE}CHANGE VIA SECURITY CODE{Colors.END}")
    print(f" {Colors.MAGENTA}⊛ {Colors.RED}[0] CANCEL & GO BACK{Colors.END}\n")
    
    choice = input_prompt("Select Method")
    if choice == "0":
        return
    if choice not in ["1", "2"]:
        print_error("Invalid option selected!")
        return wait_for_enter()

    access_token = input_prompt("Enter Access Token")
    print("")
    check_bind_info(access_token, show_raw=False)
    
    try:
        url_info = "https://100067.connect.garena.com/game/account_security/bind:get_bind_info"
        info_payload = {'app_id': "100067", 'access_token': access_token}
        info_headers = {'User-Agent': "GarenaMSDK/4.0.30"}
        r_info = requests.get(url_info, params=info_payload, headers=info_headers, timeout=10)
        old_email = r_info.json().get("email", "")
    except:
        old_email = ""
        
    if not old_email:
        print_error("No currently bound email found! You cannot use 'Change Bind' without an existing email.")
        return wait_for_enter()
    
    headers = {
        "User-Agent": "GarenaMSDK/4.0.30",
        "Content-Type": "application/x-www-form-urlencoded",
        "Accept": "application/json"
    }
    
    identity_token = None
    total_steps = 5 if choice == "1" else 4
    current_step = 1

    if choice == "1":
        print_step(current_step, total_steps, f"Sending OTP to {old_email}...")
        url_send = "https://100067.connect.garena.com/game/account_security/bind:send_otp"
        data = {"email": old_email, "locale": "en_PK", "region": "PK", "app_id": "100067", "access_token": access_token}
        r = requests.post(url_send, headers=headers, data=data)
        format_response(r.text, "Send Old Email OTP")
        current_step += 1
            
        otp_old = input_prompt(f"Enter OTP from {old_email}")
            
        print_step(current_step, total_steps, "Verifying Old Email Identity...")
        url_verify_identity = "https://100067.connect.garena.com/game/account_security/bind:verify_identity"
        data = {"email": old_email, "app_id": "100067", "access_token": access_token, "otp": otp_old}
        r = requests.post(url_verify_identity, headers=headers, data=data)
        format_response(r.text, "Verify Identity")
        current_step += 1
        
        try: identity_token = r.json().get("identity_token")
        except: pass

    else:
        sec_code = input_prompt("Enter 6-digit Security Code")
        
        hashed_sec_code = hashlib.sha256(sec_code.encode('utf-8')).hexdigest()
        
        print_step(current_step, total_steps, "Verifying Identity via Security Code...")
        url_verify_identity = "https://100067.connect.garena.com/game/account_security/bind:verify_identity"
        data = {"email": old_email, "app_id": "100067", "access_token": access_token, "secondary_password": hashed_sec_code}
        r = requests.post(url_verify_identity, headers=headers, data=data)
        format_response(r.text, "Verify Identity")
        current_step += 1
        
        try: identity_token = r.json().get("identity_token")
        except: pass

    if identity_token:
        print_success("Identity Token Extracted!")
    else:
        print_error("No identity token received or verification failed!")
        return wait_for_enter()

    new_email = input_prompt("Enter New Email")

    print_step(current_step, total_steps, f"Sending OTP to {new_email}...")
    url_send = "https://100067.connect.garena.com/game/account_security/bind:send_otp"
    data = {"email": new_email, "locale": "en_PK", "region": "PK", "app_id": "100067", "access_token": access_token}
    r = requests.post(url_send, headers=headers, data=data)
    format_response(r.text, "Send New Email OTP")
    current_step += 1
    
    otp_new = input_prompt(f"Enter OTP from {new_email}")

    print_step(current_step, total_steps, "Verifying New Email OTP...")
    url_verify_otp = "https://100067.connect.garena.com/game/account_security/bind:verify_otp"
    data = {"email": new_email, "app_id": "100067", "access_token": access_token, "otp": otp_new}
    r = requests.post(url_verify_otp, headers=headers, data=data)
    format_response(r.text, "Verify OTP")
    current_step += 1

    verifier_token = None
    try:
        verifier_token = r.json().get("verifier_token")
        if verifier_token:
            print_success("Verifier Token Extracted!")
        else:
            print_error("No verifier token received!")
            return wait_for_enter()
    except:
        return wait_for_enter()

    print_step(current_step, total_steps, "Creating Rebind Request...")
    url_rebind = "https://100067.connect.garena.com/game/account_security/bind:create_rebind_request"
    data = {"identity_token": identity_token, "email": new_email, "app_id": "100067", "verifier_token": verifier_token, "access_token": access_token}
    r = requests.post(url_rebind, headers=headers, data=data)
    format_response(r.text, "Rebind Request")

    wait_for_enter()


def unbind_email():
    draw_header("UNBIND EMAIL")
    
    print(f" {Colors.CYAN}CHOOSE UNBIND METHOD:{Colors.END}")
    print(f" {Colors.MAGENTA}⊛ [{Colors.WHITE}1{Colors.MAGENTA}] {Colors.WHITE}UNBIND VIA OTP{Colors.END}")
    print(f" {Colors.MAGENTA}⊛ [{Colors.WHITE}2{Colors.MAGENTA}] {Colors.WHITE}UNBIND VIA SECURITY CODE{Colors.END}")
    print(f" {Colors.MAGENTA}⊛ {Colors.RED}[0] CANCEL & GO BACK{Colors.END}\n")
    
    choice = input_prompt("Select Method")
    if choice == "0":
        return
    if choice not in ["1", "2"]:
        print_error("Invalid option selected!")
        return wait_for_enter()

    access_token = input_prompt("Enter Access Token")
    print("")
    check_bind_info(access_token, show_raw=False)
    

    try:
        url_info = "https://100067.connect.garena.com/game/account_security/bind:get_bind_info"
        info_payload = {'app_id': "100067", 'access_token': access_token}
        info_headers = {'User-Agent': "GarenaMSDK/4.0.30"}
        r_info = requests.get(url_info, params=info_payload, headers=info_headers, timeout=10)
        email = r_info.json().get("email", "")
    except:
        email = ""
        
    if not email:
        print_error("No currently bound email found! You cannot use 'Unbind' without an existing email.")
        return wait_for_enter()
    
    headers = {
        "User-Agent": "GarenaMSDK/4.0.30",
        "Content-Type": "application/x-www-form-urlencoded",
        "Accept": "application/json"
    }

    identity_token = None

    if choice == "1":
        print_step(1, 3, f"Sending OTP to {email}...")
        send_otp_url = "https://100067.connect.garena.com/game/account_security/bind:send_otp"
        send_otp_data = {"email": email, "locale": "en_PK", "region": "PK", "app_id": "100067", "access_token": access_token}
        resp = requests.post(send_otp_url, headers=headers, data=send_otp_data)
        format_response(resp.text, "Send OTP")
        
        otp = input_prompt(f"Enter OTP from {email}")
        
        print_step(2, 3, "Verifying Identity...")
        verify_url = "https://100067.connect.garena.com/game/account_security/bind:verify_identity"
        verify_data = {"email": email, "app_id": "100067", "access_token": access_token, "otp": otp}
        resp = requests.post(verify_url, headers=headers, data=verify_data)
        format_response(resp.text, "Verify Identity")
        
        try: identity_token = resp.json().get("identity_token")
        except: pass
        step_final = 3

    else:
        sec_code = input_prompt("Enter 6-digit Security Code")
        
        hashed_sec_code = hashlib.sha256(sec_code.encode('utf-8')).hexdigest()
        
        print_step(1, 2, "Verifying Identity via Security Code...")
        verify_url = "https://100067.connect.garena.com/game/account_security/bind:verify_identity"
        verify_data = {"email": email, "app_id": "100067", "access_token": access_token, "secondary_password": hashed_sec_code}
        resp = requests.post(verify_url, headers=headers, data=verify_data)
        format_response(resp.text, "Verify Identity")
        
        try: identity_token = resp.json().get("identity_token")
        except: pass
        step_final = 2

    if identity_token:
        print_success("Identity Token Extracted!")
    else:
        print_error("Identity verification failed!")
        return wait_for_enter()

    total_steps = 3 if choice == "1" else 2
    print_step(step_final, total_steps, "Creating Unbind Request...")
    unbind_url = "https://100067.connect.garena.com/game/account_security/bind:create_unbind_request"
    unbind_data = {"app_id": "100067", "access_token": access_token, "identity_token": identity_token}
    resp = requests.post(unbind_url, headers=headers, data=unbind_data)
    format_response(resp.text, "Unbind Request")
    
    wait_for_enter()


def cancel_bind():
    draw_header("CANCEL BIND REQUEST")
    
    access_token = input_prompt("Enter Access Token")
    print("")
    check_bind_info(access_token, show_raw=False)
    
    print_step(1, 1, "Creating Cancel Request...")
    url = "https://100067.connect.garena.com/game/account_security/bind:cancel_request"
    headers = {
        "User-Agent": "GarenaMSDK/4.0.30",
        "Content-Type": "application/x-www-form-urlencoded",
        "Accept": "application/json"
    }
    data = {"app_id": "100067", "access_token": access_token}
    response = requests.post(url, headers=headers, data=data)
    
    format_response(response.text, "Cancel Request")
    wait_for_enter()



def bind_info():
    draw_header("CHECK BIND INFO")
    access_token = input_prompt("Enter Access Token")
    print("")
    check_bind_info(access_token, show_raw=False)
    wait_for_enter()


def eat_to_access_token():
    draw_header("EAT TO ACCESS TOKEN")
    
    user_input = input_prompt("Enter EAT Token OR Full EAT URL")
    
    eat_token = None
    if "http" in user_input or "?" in user_input:
        parsed_url = urllib.parse.urlparse(user_input)
        query_params = urllib.parse.parse_qs(parsed_url.query)
        if 'eat' in query_params:
            eat_token = query_params['eat'][0]
    else:
        eat_token = user_input.strip()
        
    if not eat_token:
        print_error("Could not find an EAT token in your input.")
        return wait_for_enter()
        
    print_step(1, 1, "Contacting Server & Following Redirects...")
    
    api_url = f"https://api-otrss.garena.com/support/callback/?access_token={eat_token}"
    headers = {
        "User-Agent": "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/114.0.0.0 Mobile Safari/537.36"
    }
    
    try:
        response = requests.get(api_url, headers=headers, allow_redirects=True, timeout=15)
        parsed_final = urllib.parse.urlparse(response.url)
        final_params = urllib.parse.parse_qs(parsed_final.query)
        
        if 'access_token' in final_params:
            access_token = final_params['access_token'][0]
            account_id = final_params.get('account_id', ['Unknown'])[0]
            nickname = final_params.get('nickname', ['Unknown'])[0]
            region = final_params.get('region', ['Unknown'])[0]
            

            print(f"\n\033[92m●{'═' * 19} \033[97m\033[1mSUCCESS\033[0m \033[92m{'═' * 20}●\033[0m")
            print(f" \033[96mNickname    :\033[0m \033[97m{urllib.parse.unquote(nickname)}\033[0m")
            print(f" \033[96mAccount ID  :\033[0m \033[97m{account_id}\033[0m")
            print(f" \033[96mRegion      :\033[0m \033[97m{region}\033[0m")
            print(f" \033[96mAccess Token:\033[0m\n \033[93m{access_token}\033[0m")
            print(f"\033[92m●{'═' * 48}●\033[0m")
            
        else:
            print_error("Access token not found. The token might be expired or invalid.")
            
    except Exception as e:
        print_error(f"Failed to generate access token: {str(e)}")
        
    wait_for_enter()


def revoke_access_token():
    draw_header("REVOKE ACCESS TOKEN")
    
    access_token = input_prompt("Enter Access Token to Revoke")
    if not access_token:
        print_error("Token cannot be empty.")
        return wait_for_enter()
        
    print_step(1, 2, "Checking Token Status & Fetching Info...")
    
    api_url = f"https://api-otrss.garena.com/support/callback/?access_token={access_token}"
    headers = {
        "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/115.0.0.0 Safari/537.36"
    }
    
    nickname = "Unknown"
    account_id = "Unknown"
    region = "Unknown"
    is_valid = False
    
    try:
        res = requests.get(api_url, headers=headers, allow_redirects=True, timeout=15)
        parsed = urllib.parse.urlparse(res.url)
        params = urllib.parse.parse_qs(parsed.query)
        
        if 'access_token' in params:
            is_valid = True
            nickname = urllib.parse.unquote(params.get('nickname', ['Unknown'])[0])
            account_id = params.get('account_id', ['Unknown'])[0]
            region = params.get('region', ['Unknown'])[0]
    except Exception:
        pass
        
    if not is_valid:
        print_error("Token is already invalid, expired, or revoked!")
        return wait_for_enter()
        
    print_success(f"Token is Valid!")
    
    print_step(2, 2, "Revoking Token Access (Logging Out)...")
    
    refresh_token = "1380dcb63ab3a077dc05bdf0b25ba4497c403a5b4eae96d7203010eafa6c83a8"
    logout_url = f"https://100067.connect.garena.com/oauth/logout?access_token={access_token}&refresh_token={refresh_token}"
    
    try:
        logout_res = requests.get(logout_url, headers=headers, timeout=15)
        
        if logout_res.status_code == 200 and "error" not in logout_res.text:

            print(f"\n\033[92m●{'═' * 19} \033[97m\033[1mREVOKED\033[0m \033[92m{'═' * 20}●\033[0m")
            print(f" \033[96mNickname    :\033[0m \033[97m{nickname}\033[0m")
            print(f" \033[96mAccount ID  :\033[0m \033[97m{account_id}\033[0m")
            print(f" \033[96mRegion      :\033[0m \033[97m{region}\033[0m")
            print(f" \033[96mStatus      :\033[0m \033[92mSuccessfully Logged Out & Revoked\033[0m")
            print(f"\033[92m●{'═' * 48}●\033[0m\n")
        else:
            print_error("Failed to revoke token! Server responded with an error.")
            
    except Exception as e:
        print_error(f"Error while revoking token: {str(e)}")
        
    wait_for_enter()


def access_to_jwt():
    draw_header("ACCESS TOKEN TO JWT")

    token = input_prompt("Enter Access Token")
    if not token:
        print_error("Empty Input! Token cannot be blank.")
        return wait_for_enter()

    print_step(1, 2, "Resolving Open ID from Access Token...")
    oId, p_hint = _resolve_open_id(token)
    if oId:
        print_success(f"Open ID Extracted: {oId}")
        print_step(2, 2, f"Generating {OB_VERSION} JWT via MajorLogin...")
        ml, err = _major_login_ob56(token, oId, platform=p_hint)
        if ml and ml.get("jwt"):
            jwt_token = ml["jwt"]
            meta = _decode_jwt_meta(jwt_token)
            print("\n" + f"\033[92m●{'═' * 16} \033[97m\033[1mJWT GENERATED ({OB_VERSION})\033[0m \033[92m{'═' * 10}●\033[0m\n")
            if meta.get("uid"):
                print(f" {Colors.CYAN}● UID    :{Colors.END} {Colors.WHITE}{meta['uid']}{Colors.END}")
            if meta.get("name"):
                print(f" {Colors.CYAN}● Name   :{Colors.END} {Colors.WHITE}{meta['name']}{Colors.END}")
            if meta.get("region"):
                print(f" {Colors.CYAN}● Region :{Colors.END} {Colors.WHITE}{meta['region']}{Colors.END}")
            print(f"\n {Colors.GREEN}⊛ Game JWT Token:{Colors.END}\n")
            print(f" \033[1;92m{jwt_token}\033[0m\n")
            print(f"\033[92m●{'═' * 48}●\033[0m")
            return wait_for_enter()
        print_error(f"Direct MajorLogin failed: {err}")
        return wait_for_enter()

    print_info("Open ID not returned locally; trying fallback API...")
    url = f"https://acesstojwt-sigma.vercel.app/token?access_token={token}"
    headers = {
        "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    }

    try:
        response = requests.get(url, headers=headers, timeout=15)

        if response.status_code == 200:
            raw_text = response.text.strip()
            jwt_token = None

            try:
                data = json.loads(raw_text)
                if isinstance(data, dict) and "token" in data:
                    jwt_token = data["token"]
            except Exception:
                jwt_token = raw_text

            if jwt_token and (jwt_token.startswith("ey") or len(jwt_token) > 20):
                print("\n" + f"\033[92m●{'═' * 16} \033[97m\033[1mJWT GENERATED\033[0m \033[92m{'═' * 17}●\033[0m\n")
                print(f" {Colors.GREEN}⊛ Game JWT Token:{Colors.END}\n")
                print(f" \033[1;92m{jwt_token}\033[0m\n")
                print(f"\033[92m●{'═' * 48}●\033[0m")
            else:
                print_error("Invalid response or token format received from server.")
                print(f" {Colors.DIM}Raw Response: {raw_text[:100]}{Colors.END}")
        else:
            print_error(f"Server Error! HTTP Status Code: {response.status_code}")

    except Exception as e:
        print_error(f"Connection Failed: {str(e)}")

    wait_for_enter()


def ban_account():
    draw_header("BAN ACCOUNT (ACCESS TOKEN TO BAN)")
    
    token = input_prompt("Enter Access Token")
    if not token:
        print_error("Empty Input! Token cannot be blank.")
        return wait_for_enter()
        
    print_step(1, 1, "Sending Ban Request to API Server...")
    
    url = f"https://toji-api-jwt.vercel.app/ban?token={token}"
    headers = {
        "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    }
    
    try:
        response = requests.get(url, headers=headers, timeout=20)
        print("\n" + f"\033[92m●{'═' * 16} \033[97m\033[1mAPI RESPONSE\033[0m \033[92m{'═' * 17}●\033[0m\n")
        
        if response.status_code == 200:
            raw_text = response.text.strip()
            try:
                parsed_json = json.loads(raw_text)
                print(f"{Colors.GREEN} ⊛ Raw JSON Response:{Colors.END}")
                print(f" {Colors.WHITE}{json.dumps(parsed_json, indent=4)}{Colors.END}")
            except Exception:
                print(f" {Colors.WHITE}{raw_text}{Colors.END}")
        else:
            print_error(f"Server Alert! HTTP Status Code: {response.status_code}")
            print(f" {Colors.DIM}Response: {response.text}{Colors.END}")
            
        print(f"\n\033[92m●{'═' * 48}●\033[0m")
    except Exception as e:
        print_error(f"Connection Failed: {str(e)}")
        
    wait_for_enter()


OB_VERSION = "OB56"
CLIENT_VERSION = "1.135.4"
CLIENT_VERSION_CODE = "2019121489"
UNITY_VERSION = "2018.4.12f1"
UNITY_USER_AGENT = f"UnityPlayer/{UNITY_VERSION} (UnityWebRequest/1.0, libcurl/8.5.0-DEV)"
LOGIN_URL = "https://loginbp.ppmainecoonghj.com"

AeSkEy = b'4>!?DMF*4U+:T$.4'
AeSiV  = b'tru1*eN!tIC.b}j~'

_OB56_102 = bytes.fromhex("4a521717585a5f0848530e170e58110d173a5d0508545c730914076a1507525b436b5a0162")
_OB56_108 = bytes.fromhex(
    "474752450101010074020000a1c032da9739fca9d42675b36ae2d8bb1eb62363db9e9aacf5e31b69bba429f196af2a8d"
    "07fc613241718f7b614109fa3ad737f74ed07d8102719606abe4a08b9535b4edebc820f32a71b5ec6c13691b95ff26dc"
    "3fc04c7b56961743ba398580cc82fe653005f417a05814f4d9a724a4b0c88954c141c765de7ee4833cf72db56cb65b04"
    "1440fbc85cb901eb6a8c391989645e18233d40eb488411d71cda9af027b9746d05a8d4eafa737db9dd4a876eee8ccb5a"
    "7d76ae9ac3c786a2e601bc0ebd50696a34b3b0e0e6ba74b4608cd73b3a513acda9eddc05d23dad74b4840d99e1c7abb7"
    "d880c1519806124ba63aeda42a5658e45b7311d5a7d0e1d1e17c95bb83c9f23c6d5ffa32ef2aa1314084727fff95704f"
    "5194e2f79cd02c5dd5407a31fade65f53246d7f1f2672ebad8ecbd5cef2f55358f20307b80642f2b694bb34bb51a3eeb"
    "f615f9e0dc8157f15adea4fb1187daeaf11141c5f4299bdfebf5da802ffcaa2d2c1dcda0ecba2af2fb95a03a93a60189"
    "508f1d55a3e8759fc12f1589a40be776f941250127a3a4c50cfb3c5272201181c615a479ff73b269f4d0ad427ec9579fe"
    "c714ce46821db1285f3aa6c4ac08c18d209dd1db665c497f24926fb63ffc299236bc12b8b0a8eec7b02fa1bd2a0d163b"
    "52520706a96aeda5b715144ad6f43760ac1b8e64d5513c4eb0a7beb8f1fc45acc92a8f7cee77fee3e3411a94fb81921a"
    "b347a61284d2031899677a0efe11a4fa40a46e53ff3d9e1e333de215eeaab16d8f16885c45f1a11cf28d4fe3d08f58d3"
    "4a0a326bb9bc4374fc5ebf3f8df781630b04d106791397c26a37f891aeb1722b72c3c21789f0753d63d508b2705d62a4b"
    "5671aefae8e902c041dea04bdbf71523a85bbbb3798e162133017d4751665cd1f6f3959dd5d48d7873541b8c0ade5731"
    "e94b8177f6b089"
)

def enc(d): return AES.new(AeSkEy, AES.MODE_CBC, AeSiV).encrypt(pad(d, 16))
def dec(d): return unpad(AES.new(AeSkEy, AES.MODE_CBC, AeSiV).decrypt(d), 16)

def _enc_varint(v):
    out = bytearray()
    while True:
        b = v & 0x7F
        v >>= 7
        if v:
            out.append(b | 0x80)
        else:
            out.append(b)
            break
    return bytes(out)

def _pb_encode_dict(fields):
    out = bytearray()
    for k in sorted(fields.keys()):
        v = fields[k]
        if v is None:
            continue
        if isinstance(v, bool):
            v = int(v)
        if isinstance(v, int):
            out.extend(_enc_varint((k << 3) | 0) + _enc_varint(v))
        elif isinstance(v, bytes):
            out.extend(_enc_varint((k << 3) | 2) + _enc_varint(len(v)) + v)
        else:
            b = str(v).encode("utf-8")
            out.extend(_enc_varint((k << 3) | 2) + _enc_varint(len(b)) + b)
    return bytes(out)

def build_majorlogin(tok, open_id, p_type, region="BD"):
    import uuid
    reg = str(region or "BD").upper()
    plat_str = str(p_type or "4")
    plat_int = int(plat_str) if plat_str.isdigit() else 4
    oid_seed = sum(ord(c) for c in str(open_id or "0"))
    dev_uuid = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"jxe_{open_id}"))
    fields = {
        3: str(datetime.now())[:-7],
        4: "free fire",
        5: 1 if plat_str in ("1", "4") else plat_int,
        7: CLIENT_VERSION,
        8: "Android OS 14 / API-34 (UP1A.231005.007/E135FXXSEEZE2)",
        9: "Handheld",
        10: "airtel",
        11: "CarrierDataNetwork",
        12: 1672,
        13: 750,
        14: "338",
        15: "ARMv7 VFPv3 NEON | 2002 | 8",
        16: 3702,
        17: "Mali-G52",
        18: "OpenGL ES 3.2 v1.r38p1-01bet0-mbs2v41_0.6d20ec041e51b2f2d25dfc265586ebe8",
        19: f"Google|{dev_uuid}",
        20: "103.145.112.210",
        21: "en",
        22: str(open_id),
        23: plat_str,
        24: "Handheld",
        25: "samsung SM-E135F",
        26: reg,
        29: str(tok),
        30: 1,
        41: "airtel",
        42: "Cellular",
        57: "dd9d4c174e0472d34b7fd34bd5924bc9" if reg == "IND" else "7428b253defc164018c604a1ebbfebdf",
        60: 52037, 61: 5355, 62: 3723, 63: 3, 64: 5483, 65: 52037, 66: 5483, 67: 52037,
        73: 3 if reg == "IND" else 1,
        74: "/data/app/~~OlJmIW-Yzl-44x2WnJP4Nw==/com.garena.game.ffi-_eDk_pQQMiFk1YUeqwJBvQ==/lib/arm64" if reg == "IND" else "/data/app/com.dts.freefireth-luEmAzOfnaLrcevaINXDzw==/lib/arm64",
        76: 3 if reg == "IND" else 1,
        77: "dd9d4c174e0472d34b7fd34bd5924bc9|/data/app/~~OlJmIW-Yzl-44x2WnJP4Nw==/com.garena.game.ffi-_eDk_pQQMiFk1YUeqwJBvQ==/base.apk" if reg == "IND" else "2005116b63d621a3d42d55a46afff998|/data/app/com.dts.freefireth-luEmAzOfnaLrcevaINXDzw==/base.apk",
        78: 3, 79: 2, 81: "64", 83: CLIENT_VERSION_CODE,
        86: "OpenGLES2", 87: 8191, 88: plat_int,
        90: "Mumbai" if reg == "IND" else "Khulna",
        91: "A" if reg == "IND" else "D",
        92: 9000 + (oid_seed % 9000),
        93: "android",
        94: "KqsHT3Yeqo3RLRl8efNiL3aL/1SHwlSrtK0DwNAqdkNBQz70TeVy+icaIwuR3UK4b65Uf3IG5xBFEv0uu+jQZI+rOYCmNCsXjJT4QcZaYgoaaUGG",
        95: 111107,
        96: '{"cur_rate":null,"support_etc2":false}',
        97: 1, 98: 1, 99: plat_str, 100: plat_str,
        102: _OB56_102, 103: 1, 104: 53792, 105: 1,
        106: "https://dl-tata.freefireind.in/live/ABHotUpdates/|https://core-tata.freefireind.in/live/ABHotUpdates/|dff941d41e6e3a9e76f05ed71fdc8d87" if reg == "IND" else "https://dl-bs.ggpolarbear.com/live/ABHotUpdates/|https://core-bs.ggpolarbear.com/live/ABHotUpdates/|6a424c8e961f5b2ca2bb70259b5a2685",
        107: "1.763c4ba554933976" if reg == "IND" else "1.ca0297f5195a4bdf",
        108: _OB56_108,
    }
    return enc(_pb_encode_dict(fields))

def _decode_jwt_meta(jwt_token):
    try:
        payload_b64 = jwt_token.split('.')[1]
        payload_b64 += "=" * ((4 - len(payload_b64) % 4) % 4)
        decoded = json.loads(base64.urlsafe_b64decode(payload_b64).decode('utf-8'))
        p_id = decoded.get("external_type", 0)
        return {
            "name": urllib.parse.unquote(str(decoded.get("nickname", "Unknown"))),
            "uid": decoded.get("account_id", "Unknown"),
            "region": str(decoded.get("lock_region", "BD") or "BD").upper(),
            "platform": PLATFORM_MAP.get(p_id, f"Unknown ({p_id})"),
        }
    except Exception:
        return {}

def _resolve_open_id(token):
    oId, p_hint = None, None
    try:
        r = requests.get(f"https://100067.connect.garena.com/oauth/token/inspect?token={token}", headers={"User-Agent": "Mozilla/5.0"}, timeout=6).json()
        oId = r.get("open_id")
        p_hint = r.get("platform")
    except Exception:
        pass
    if not oId:
        try:
            uid_headers = {"access-token": token, "user-agent": "Mozilla/5.0"}
            uid_res = requests.get("https://prod-api.reward.ff.garena.com/redemption/api/auth/inspect_token/", headers=uid_headers, verify=False, timeout=6).json()
            uid = uid_res.get("uid")
            if uid:
                openid_res = requests.post("https://topup.pk/api/auth/player_id_login", json={"app_id": 100067, "login_id": str(uid)}, verify=False, timeout=6).json()
                oId = openid_res.get("open_id")
        except Exception:
            pass
    return oId, p_hint

def _parse_majorlogin_bytes(content):
    for off in [0, 64] + list(range(min(128, len(content)))):
        if off >= len(content):
            break
        try:
            res = mLrPb.MajorLoginRes()
            res.ParseFromString(content[off:])
            if res.token and "." in res.token:
                return res
        except Exception:
            continue
    return None

def _major_login_ob56(access_token, open_id, platform=None, region="BD"):
    platforms = [int(platform)] if platform and str(platform).isdigit() else [4, 8, 3, 6]
    last_err = ""
    for p_type in platforms:
        pl = build_majorlogin(access_token, open_id, p_type, region=region)
        headers = {
            "Host": "loginbp.ppmainecoonghj.com",
            "User-Agent": UNITY_USER_AGENT,
            "Accept": "*/*",
            "Accept-Encoding": "deflate, gzip",
            "Content-Type": "application/x-www-form-urlencoded",
            "X-GA": "v1 1",
            "X-GA-SV": str(int(time.time())),
            "X-Unity-Version": UNITY_VERSION,
            "ReleaseVersion": OB_VERSION,
        }
        try:
            x = requests.post(f"{LOGIN_URL}/MajorLogin", headers=headers, data=pl, timeout=12, verify=False)
            if x.status_code == 200:
                res = _parse_majorlogin_bytes(x.content)
                if not res:
                    try:
                        res = _parse_majorlogin_bytes(dec(x.content))
                    except Exception:
                        pass
                if res and res.token:
                    srv = (res.server_url or "").strip()
                    if srv and not srv.startswith(("http://", "https://")):
                        srv = "https://" + srv
                    return {
                        "jwt": res.token,
                        "platform": p_type,
                        "region": (res.lock_region or res.noti_region or region or "BD").upper(),
                        "server_url": srv.rstrip("/"),
                    }, None
                last_err = "JWT missing in MajorLogin response"
            else:
                last_err = f"HTTP {x.status_code}: {x.text[:100]}"
        except Exception as e:
            last_err = str(e)
    return None, last_err or "MajorLogin failed across all platforms"

def _client_url_for_region(region, server_url=""):
    r = str(region or "BD").upper()
    s = str(server_url or "").strip().rstrip("/")
    if r == "IND":
        if not s or "ppmainecoonghj.com" in s:
            return "https://clientbp.freefireind.in"
    if r in ("BR", "US", "NA", "SAC"):
        if not s or "ppmainecoonghj.com" in s:
            return "https://client.us.freefiremobile.com"
    return s or "https://clientbp.ppmainecoonghj.com"

def read_varint(data, offset):
    res = 0; shift = 0
    while True:
        if offset >= len(data): break
        b = data[offset]; offset += 1
        res |= (b & 0x7f) << shift
        if not (b & 0x80): break
        shift += 7
    return res, offset

def parse_record(data):
    rec = {}; offset = 0
    while offset < len(data):
        tag, offset = read_varint(data, offset)
        wt, f = tag & 7, tag >> 3
        if wt == 0:
            val, offset = read_varint(data, offset)
            if f == 1: rec['ts'] = val
            elif f == 2: rec['ram'] = val
        elif wt == 2:
            length, offset = read_varint(data, offset)
            val = data[offset:offset+length]; offset += length
            if f == 3: rec['dev'] = val.decode(errors='ignore')
            elif f == 4: rec['arch'] = val.decode(errors='ignore')
        else: break
    return rec

def parse_history_protobuf(data):
    records = []; offset = 0
    while offset < len(data):
        tag, offset = read_varint(data, offset)
        wt, f = tag & 7, tag >> 3
        if wt == 0: val, offset = read_varint(data, offset)
        elif wt == 2:
            length, offset = read_varint(data, offset)
            val = data[offset:offset+length]; offset += length
            if f == 1: records.append(parse_record(val))
        else: break
    return records

def login_history():
    draw_header("GET LOGIN HISTORY")
    
    token = input_prompt("Enter Access Token OR Game JWT Token")
    if not token:
        print_error("Empty Input! Token cannot be blank.")
        return wait_for_enter()

    jwt_token = None
    srv_url = ""

    if token.startswith("ey") and "." in token:
        jwt_token = token
        print_success("Detected valid JWT Token.")
    else:
        print_step(1, 2, "Resolving Open ID from Access Token...")
        oId, p_hint = _resolve_open_id(token)

        if not oId:
            print_error("Failed to extract Open ID. Token is likely invalid or expired.")
            return wait_for_enter()

        print_success(f"Open ID Extracted: {oId}")
        print_step(2, 2, f"Generating {OB_VERSION} Session via MajorLogin...")

        ml, ml_err = _major_login_ob56(token, oId, platform=p_hint)
        if ml and ml.get("jwt"):
            jwt_token = ml["jwt"]
            srv_url = ml.get("server_url", "")
            print_success(f"JWT Token Generated Successfully via Platform ID {ml['platform']}!")
        else:
            print_error(f"MajorLogin failed ({ml_err}). Token might be blocked.")
            return wait_for_enter()

    meta = _decode_jwt_meta(jwt_token)
    region = meta.get("region", "BD")
    if meta:
        print(f"\n\033[92m●{'═' * 17} \033[97m\033[1mPLAYER INFO\033[0m \033[92m{'═' * 18}●\033[0m")
        print(f" \033[96mAccount Name:\033[0m \033[97m{meta.get('name', 'Unknown')}\033[0m")
        print(f" \033[96mAccount ID  :\033[0m \033[97m{meta.get('uid', 'Unknown')}\033[0m")
        print(f" \033[96mPlatform    :\033[0m \033[97m{meta.get('platform', 'Unknown')}\033[0m")
        print(f" \033[96mRegion      :\033[0m \033[97m{region}\033[0m")
        print(f"\033[92m●{'═' * 48}●\033[0m")

    base_url = _client_url_for_region(region, srv_url)
    host = urllib.parse.urlparse(base_url).hostname or "clientbp.ppmainecoonghj.com"

    print("")
    print_info(f"Fetching Login History Records ({region} · {host})...")
    print("")
    hH = {
        "Authorization": f"Bearer {jwt_token}",
        "X-Unity-Version": UNITY_VERSION, "X-GA": "v1 1", "X-GA-SV": str(int(time.time())),
        "ReleaseVersion": OB_VERSION,
        "Content-Type": "application/x-www-form-urlencoded",
        "User-Agent": UNITY_USER_AGENT,
        "Accept": "*/*", "Accept-Encoding": "deflate, gzip",
        "Host": host, "Connection": "Keep-Alive"
    }

    try:
        r = requests.post(f"{base_url}/GetLoginHistory", headers=hH, data=enc(b""), timeout=15, verify=False)
        if r.status_code != 200:
            print_error(f"History Request Failed: HTTP {r.status_code}")
            return wait_for_enter()
            
        try: d = dec(r.content)
        except: d = r.content
        
        records = parse_history_protobuf(d)
        
        print(f"\033[95m●{'═' * 16} \033[97m\033[1mLOGIN HISTORY\033[0m \033[95m{'═' * 17}●\033[0m\n")
        
        if not records:
            print(f" \033[93m⊛ No login history records found for this account.\033[0m")
        else:
            for i, rec in enumerate(records, 1):
                ts_raw = rec.get('ts', 0)
                try: date_str = datetime.fromtimestamp(ts_raw).strftime('%Y-%m-%d %H:%M:%S')
                except: date_str = "Invalid Format"

                dev = rec.get('dev', 'Unknown Device')
                arch = rec.get('arch', 'Unknown Architecture')
                ram = rec.get('ram', 0)

                print(f" \033[92m⊛ Record #{i}\033[0m")
                print(f"   \033[96m● Timestamp/ID :\033[0m \033[97m{ts_raw}\033[0m")
                print(f"   \033[96m● Last Login   :\033[0m \033[97m{date_str}\033[0m")
                print(f"   \033[96m● Device       :\033[0m \033[97m{dev}\033[0m")
                print(f"   \033[96m● Architecture :\033[0m \033[97m{arch}\033[0m")
                print(f"   \033[96m● Memory (RAM) :\033[0m \033[97m{ram} MB\033[0m\n")
                
        print(f"\033[95m●{'═' * 48}●\033[0m")
        
    except Exception as e:
        print_error(f"Connection or Decoding Error: {str(e)}")

    wait_for_enter()


def check_bound_accounts():
    draw_header("PLATFORM BIND INFO")
    
    access_token = input_prompt("Enter Access Token")
    if not access_token:
        print_error("Token cannot be blank.")
        return wait_for_enter()
        
    print("")
    print_info("Fetching platform bind data from Garena Server...")
    print("")
    
    url = "https://100067.connect.garena.com/bind/app/platform/info/get"
    params = {"access_token": access_token}
    headers = {
        "User-Agent": "GarenaMSDK/4.0.19P9(Redmi Note 5 ;Android 9;en;US;)",
        "Connection": "Keep-Alive",
        "Accept-Encoding": "gzip"
    }
    
    response = None
    try:
        response = requests.get(url, params=params, headers=headers, timeout=10)
        
        if response.status_code != 200:
            print_error(f"Failed to fetch data (HTTP {response.status_code})")
            return wait_for_enter()
            
        d = response.json()
        
        bounded_accounts = d.get("bounded_accounts", [])
        available_platforms = d.get("available_platforms", [])
                
        print(f"{Colors.MAGENTA}●{'═' * 16} {Colors.WHITE}{Colors.BOLD}PLATFORM BINDS{Colors.END} {Colors.MAGENTA}{'═' * 16}●{Colors.END}\n")
        
        print(f" {Colors.GREEN}⊛ BOUND ACCOUNTS:{Colors.END}")
        if not bounded_accounts:
            print(f"   {Colors.YELLOW}● No third-party platforms are currently bound.{Colors.END}")
        else:
            for p_id in bounded_accounts:
                p_name = PLATFORM_MAP.get(p_id, f"Unknown ({p_id})")
                print(f"   {Colors.CYAN}●{Colors.END} {Colors.WHITE}{p_name}{Colors.END}")
                
        print("")
        
        print(f" {Colors.BLUE}⊛ AVAILABLE PLATFORMS:{Colors.END}")
        if not available_platforms:
            print(f"   {Colors.DIM}● None{Colors.END}")
        else:
            for p_id in available_platforms:
                p_name = PLATFORM_MAP.get(p_id, f"Unknown ({p_id})")
                print(f"   {Colors.DIM}● {p_name}{Colors.END}")
                
        print(f"\n{Colors.MAGENTA}●{'═' * 48}●{Colors.END}")
        
    except Exception as e:
        print_error(f"Error fetching platform info: {str(e)}")
        if response is not None:
            print_error(f"Raw response: {response.text[:150]}")
        
    wait_for_enter()


def owner_details():
    draw_header("OWNER DETAILS")
    
    print(f"\n\033[96m●{'═' * 16} \033[97m\033[1mDEVELOPER INFO\033[0m \033[96m{'═' * 16}●\033[0m\n")
    
    print(f" \033[96m⊛ Developer Name :\033[0m \033[97m@Itz_Jahid_X\033[0m")
    print(f" \033[96m⊛ Telegram       :\033[0m \033[97m⊛ @Itz_Jahid_X\033[0m")
    print(f" \033[96m⊛ Channel:\033[0m \033[97mhttps://t.me/Jahid_x_Empire\033[0m")
    print(f" \033[96m⊛ Tool Version   :\033[0m \033[92mV3.0 (Premium / Secure)\033[0m")
    
    print(f"\n\033[96m●{'═' * 18} \033[97m\033[1mSPECIAL NOTE\033[0m \033[96m{'═' * 16}●\033[0m\n")
    
    print(f" \033[93mThank you for using Our Bind Tool!\033[0m")
    print(f" \033[97mThis tool was created to provide a fast, secure,\033[0m")
    print(f" \033[97mand reliable way to manage Garena Bind Accounts.\033[0m")
    print(f" \033[97mPlease report any bugs directly on Telegram.\033[0m")
    
    print(f"\n\033[96m●{'═' * 48}●\033[0m")
    
    wait_for_enter()


def show_menu():
    draw_header()
    print(f" {Colors.CYAN}MENU OPTIONS:{Colors.END}")
    
    options = [
        ("1", "CHECK BIND INFO"),
        ("2", "BIND EMAIL"),
        ("3", "UNBIND EMAIL"),
        ("4", "CHANGE BIND EMAIL"),
        ("5", "CANCEL BIND REQUEST"),
        ("6", "EAT TO ACCESS TOKEN"),
        ("7", "REVOKE ACCESS TOKEN"),
        ("8", "GET LOGIN HISTORY"),
        ("9", "CHECK BOUND ACCOUNTS"),
        ("10", "ACCESS TOKEN TO JWT"),
        ("11", "OWNER DETAILS"),
        ("12", "ACCESS TOKEN TO BAN (UNDER MAINTANENCE)")
    ]
    
    for num, text in options:
        print(f" {Colors.MAGENTA}⊛ [{Colors.WHITE}{num}{Colors.MAGENTA}] {Colors.WHITE}{text}{Colors.END}")
    
    print(f" {Colors.MAGENTA}⊛ {Colors.RED}[0] EXIT{Colors.END}")
    
    print(f"\n{Colors.MAGENTA}●{'═' * 48}●{Colors.END}\n")

def main():
    while True:
        show_menu()
        choice = input_prompt("Select Option")
        
        if choice == "1":
            bind_info()
        elif choice == "2":
            bind_email()
        elif choice == "3":
            unbind_email()
        elif choice == "4":
            change_bind_email()
        elif choice == "5":
            cancel_bind()
        elif choice == "6":
            eat_to_access_token()
        elif choice == "7":
            revoke_access_token()
        elif choice == "8":
            login_history()
        elif choice == "9":
            check_bound_accounts()
        elif choice == "10":
            access_to_jwt()
        elif choice == "11":
            owner_details()
        elif choice == "12":
            ban_account()
        elif choice == "0":
            clear_screen()
            print(f"\n {Colors.MAGENTA}⊛ {Colors.GREEN}Safely Exited. Bye! 👋{Colors.END}\n")
            sys.exit(0)
        else:
            print(f"\n {Colors.RED}⊛ Invalid option! Please try again.{Colors.END}")
            time.sleep(1.5)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print(f"\n\n {Colors.MAGENTA}⊛ {Colors.GREEN}Safely Exited. Bye! 👋{Colors.END}\n")
        sys.exit(0)
    except Exception as e:
        print(f"\n {Colors.RED}⊛ Error: {str(e)}{Colors.END}")
        input(f"\n {Colors.CYAN}» {Colors.WHITE}Press Enter to exit : {Colors.END}")