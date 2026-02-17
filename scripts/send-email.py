#!/usr/bin/env python3
"""
Sends emails via Gmail SMTP.
Self-contained email sending for session-sync skill.
"""

import smtplib
import sys
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from pathlib import Path


def send_email(gmail_address, gmail_password, to_email, subject, body_file):
    """Send email via Gmail SMTP."""

    # Read body from file
    try:
        with open(body_file, 'r') as f:
            body = f.read()
    except FileNotFoundError:
        print(f"Error: Body file not found: {body_file}", file=sys.stderr)
        return False
    except Exception as e:
        print(f"Error reading body file: {e}", file=sys.stderr)
        return False

    # Create message
    message = MIMEMultipart("alternative")
    message["Subject"] = subject
    message["From"] = gmail_address
    message["To"] = to_email

    # Add body as plain text
    part = MIMEText(body, "plain")
    message.attach(part)

    # Send via Gmail SMTP
    try:
        with smtplib.SMTP_SSL("smtp.gmail.com", 465) as server:
            server.login(gmail_address, gmail_password)
            server.sendmail(gmail_address, to_email, message.as_string())
        return True
    except smtplib.SMTPAuthenticationError:
        print("Error: Gmail authentication failed.", file=sys.stderr)
        print("Check that:", file=sys.stderr)
        print("  1. 2-Step Verification is enabled on your Google Account", file=sys.stderr)
        print("  2. You're using an App Password (not your regular password)", file=sys.stderr)
        print("  3. The App Password is correct (16 characters)", file=sys.stderr)
        return False
    except smtplib.SMTPException as e:
        print(f"Error: SMTP error occurred: {e}", file=sys.stderr)
        return False
    except Exception as e:
        print(f"Error: Failed to send email: {e}", file=sys.stderr)
        return False


def main():
    # Args: gmail_address gmail_password to_email subject body_file
    if len(sys.argv) != 6:
        print("Usage: send-email.py <gmail_address> <gmail_app_password> <to_email> <subject> <body_file>", file=sys.stderr)
        sys.exit(1)

    gmail_address = sys.argv[1]
    gmail_password = sys.argv[2]
    to_email = sys.argv[3]
    subject = sys.argv[4]
    body_file = sys.argv[5]

    success = send_email(gmail_address, gmail_password, to_email, subject, body_file)

    if success:
        print(f"✅ Email sent successfully to {to_email}")
        sys.exit(0)
    else:
        print(f"❌ Failed to send email to {to_email}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
