```bash
#!/bin/bash

# ==========================================================
# AFTERLIFE SIGNING KEYS GENERATOR (Full AOSP/LineageOS)
# Original UI by @xSkyyHinohara
# Modified certificate subject for Mohamed Elsayed
# ==========================================================

# Detect if script is being piped into bash/sh
if [ -n "$BASH_SOURCE" ]; then
    BASE_DIR=$(cd -- "$(dirname -- "$BASH_SOURCE")" && pwd)
else
    BASE_DIR=$(pwd)
fi

KEYS_DIR="$BASE_DIR/vendor/afterlife-priv/keys"

# UI Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

clear
echo -e "${BLUE}==============================================${NC}"
echo -e "${CYAN}       AFTERLIFE SIGNING KEYS GENERATOR       ${NC}"
echo -e "${BLUE}==============================================${NC}"

# 1. Dependency Check
echo -e "${YELLOW}[*] Checking dependencies...${NC}"
sleep 1
DEPENDENCIES=("openssl" "mknod" "sed" "mktemp")
MISSING_DEPS=()

for dep in "${DEPENDENCIES[@]}"; do
    if ! command -v "$dep" &> /dev/null; then
        MISSING_DEPS+=("$dep")
    fi
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${RED}[!] Error: Missing required libraries:${NC}"
    for missing in "${MISSING_DEPS[@]}"; do
        echo -e "    - $missing"
    done
    echo -e "\n${YELLOW}Install them using:${NC}"
    echo -e "sudo apt update && sudo apt install openssl coreutils"
    exit 1
else
    echo -e "${GREEN}[✔] All dependencies found.${NC}"
fi

# 2. Setup Directory
if [ -d "$KEYS_DIR" ]; then
    echo -e "${YELLOW}[*] Cleaning old keys directory...${NC}"
    rm -rf "$KEYS_DIR"
fi
mkdir -p "$KEYS_DIR"

# ==========================================================
# 3. Certificate Subject Configuration (CUSTOMIZED)
# ==========================================================

ROM_COUNTRY="EG"
ROM_STATE="Dakahlia"
ROM_CITY="Mansoura"
ROM_ORG="AfterLifeOS"
ROM_UNIT="AfterLifeRom"
ROM_EMAIL="mohamed20020093@gmail.com"

base_subject="/C=${ROM_COUNTRY}/ST=${ROM_STATE}/L=${ROM_CITY}/O=${ROM_ORG}/OU=${ROM_UNIT}"
email="emailAddress=${ROM_EMAIL}"

echo -e "${BLUE}[i] Organization:${NC} $ROM_ORG"
echo -e "${BLUE}[i] Unit:${NC} $ROM_UNIT"
echo -e "${BLUE}[i] Location:${NC} $ROM_CITY, $ROM_STATE, $ROM_COUNTRY"
echo -e "${BLUE}[i] Email:${NC} $ROM_EMAIL"

# ----------------------------------------------------------
# INTERNAL MAKE_KEY FUNCTION
# ----------------------------------------------------------
internal_make_key() {

    local name=$1
    local cn_name=$2
    local bits=$3

    local full_subj="${base_subject}/CN=${cn_name}/${email}"

    local tmpdir=$(mktemp -d)
    local one=${tmpdir}/one
    local two=${tmpdir}/two

    mknod ${one} p
    mknod ${two} p
    chmod 0600 ${one} ${two}

    ( openssl genrsa -f4 ${bits} | tee ${one} > ${two} ) &

    openssl req -new -x509 -sha256 \
        -key ${two} \
        -out ${name}.x509.pem \
        -days 10000 \
        -subj "${full_subj}" \
        > /dev/null 2>&1 &

    openssl pkcs8 \
        -in ${one} \
        -topk8 \
        -outform DER \
        -out ${name}.pk8 \
        -nocrypt \
        > /dev/null 2>&1

    wait
    rm -rf "${tmpdir}"
}

# ----------------------------------------------------------
# Batch Generation
# ----------------------------------------------------------
generate_keys_batch() {

    local type=$1
    local size=$2
    shift 2
    local keys=("$@")
    local total=${#keys[@]}
    local current=0

    echo -e "\n${YELLOW}[*] Generating $type category ($size bit)...${NC}"

    for key in "${keys[@]}"; do
        current=$((current + 1))
        echo -ne "    (${current}/${total}) Processing: ${CYAN}$key${NC}\e[K\r"

        internal_make_key "$KEYS_DIR/$key" "$ROM_ORG" "$size"
    done

    echo -e "    ${GREEN}[✔] Successfully processed $total keys.\e[K${NC}"
}

# ----------------------------------------------------------
# Keys List
# ----------------------------------------------------------
STANDARD_KEYS=(
    bluetooth
    media
    networkstack
    nfc
    otakey
    platform
    releasekey
    sdk_sandbox
    shared
    testkey
    verifiedboot
    verity
)

# ----------------------------------------------------------
# Generate Keys
# ----------------------------------------------------------
sleep 1
generate_keys_batch "STANDARD" "2048" "${STANDARD_KEYS[@]}"

# ----------------------------------------------------------
# Generate Android.bp
# ----------------------------------------------------------
echo -e "\n${YELLOW}[*] Generating Android.bp...${NC}"

cat <<EOF > "$KEYS_DIR/Android.bp"
// Generated AfterLifeOS Certificate Overrides

$(for key in "${STANDARD_KEYS[@]}"; do
echo -e "android_app_certificate {\n    name: \"$key\",\n    certificate: \"$key\",\n}\n"
done)

EOF

# ----------------------------------------------------------
# Generate keys.mk
# ----------------------------------------------------------
echo -e "${YELLOW}[*] Generating keys.mk...${NC}"

cat <<EOF > "$KEYS_DIR/keys.mk"
\$(warning "Your build will be signed using AfterLifeOS Keys")

PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/afterlife-priv/keys/releasekey

PRODUCT_CERTIFICATE_OVERRIDES := \\
EOF

cat <<EOF >> "$KEYS_DIR/keys.mk"
    AdServicesApk:releasekey \\
    FederatedCompute:releasekey \\
    HalfSheetUX:releasekey \\
    HealthConnectBackupRestore:releasekey \\
    HealthConnectController:releasekey \\
    OsuLogin:releasekey \\
    SafetyCenterResources:releasekey \\
    ServiceConnectivityResources:releasekey \\
    ServiceUwbResources:releasekey \\
    ServiceWifiResources:releasekey \\
    WifiDialog:releasekey
EOF

# ----------------------------------------------------------
# Bazel support
# ----------------------------------------------------------
cat <<EOF > "$KEYS_DIR/BUILD.bazel"
filegroup(
    name = "android_certificate_directory",
    srcs = glob(["*.pk8", "*.pem"]),
    visibility = ["//visibility:public"],
)
EOF

sleep 1
echo -e "${BLUE}==============================================${NC}"
echo -e "${GREEN}SUCCESS: All keys generated successfully!${NC}"
echo -e "Location: ${CYAN}$KEYS_DIR${NC}"
echo -e "${RED}WARNING: BACKUP YOUR KEYS AND KEEP THEM PRIVATE!${NC}"
echo -e "${BLUE}==============================================${NC}"
```
