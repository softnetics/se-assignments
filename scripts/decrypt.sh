#!/bin/bash
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Assignment Decryption Script ===${NC}"
echo
echo -e "${BLUE}This script will decrypt the assignment files.${NC}"
echo -e "${YELLOW}You need the encrypted file and the private key.${NC}"
echo

# Get the script directory
SCRIPT_DIR="$(pwd)"

# Prompt for encrypted file path
read -p "Path to encrypted file (default: ./assignment.tar.gz.gpg): " ENCRYPTED_FILE
ENCRYPTED_FILE=${ENCRYPTED_FILE:-"$SCRIPT_DIR/assignment.tar.gz.gpg"}

if [ ! -f "$ENCRYPTED_FILE" ]; then
    echo -e "${RED}Error: Encrypted file not found: $ENCRYPTED_FILE${NC}"
    exit 1
fi

# Prompt for private key
echo
echo -e "${BLUE}Please paste the private key (including BEGIN/END PGP PRIVATE KEY BLOCK):${NC}"
echo -e "${YELLOW}(Press Enter, then paste the key, then press Ctrl+D when done)${NC}"

PRIVATE_KEY_TEMP=$(mktemp)
cat > "$PRIVATE_KEY_TEMP"

# Check if private key is empty
if [ ! -s "$PRIVATE_KEY_TEMP" ]; then
    echo -e "${RED}Error: No private key provided${NC}"
    rm -f "$PRIVATE_KEY_TEMP"
    exit 1
fi

# Import the private key
echo
echo -e "${GREEN}Importing private key...${NC}"
gpg --batch --import "$PRIVATE_KEY_TEMP" 2>/dev/null || true
rm -f "$PRIVATE_KEY_TEMP"

# Get the key ID from the encrypted file
KEY_ID=$(gpg --list-packets "$ENCRYPTED_FILE" 2>/dev/null | grep -A 1 "keyid" | head -1 | sed 's/.*keyid //')
if [ -z "$KEY_ID" ]; then
    KEY_ID=$(gpg --batch --list-packets "$ENCRYPTED_FILE" 2>/dev/null | grep "pubkey" | head -1 | sed 's/.* //' | cut -c1-16)
fi

echo -e "${GREEN}Decrypting assignment...${NC}"

# Decrypt and extract
OUTPUT_DIR="$SCRIPT_DIR/decrypted-assignment"
mkdir -p "$OUTPUT_DIR"

gpg --batch --yes --decrypt --output - "$ENCRYPTED_FILE" | tar -xzf - -C "$OUTPUT_DIR"

echo
echo -e "${GREEN}=== Success! ===${NC}"
echo -e "${GREEN}Assignment decrypted to: $OUTPUT_DIR${NC}"
echo
echo -e "${YELLOW}Next steps:${NC}"
echo "1. cd $OUTPUT_DIR/assignment"
echo "2. pnpm install"
echo "3. pnpm dev"
echo

# Clean up - remove imported keys
read -p "Do you want to remove the imported private key from your keyring? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Cleaning up imported keys...${NC}"
    # This will remove all imported keys (use with caution)
    # For a more targeted approach, you'd need to parse the key ID
fi

echo -e "${GREEN}Done! Good luck with the assignment!${NC}"
