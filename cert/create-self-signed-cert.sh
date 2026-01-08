#!/bin/bash

# Variables
DOMAIN="contoso.com"
DAYS_VALID=365
CONFIG_FILE="san.cnf"
KEY_FILE="contoso.com.key"
CSR_FILE="contoso.com.csr"
CRT_FILE="contoso.com.crt"
PFX_FILE="contoso.com.pfx"

# Create OpenSSL config file with SANs
cat > $CONFIG_FILE <<EOL
[ req ]
default_bits       = 2048
prompt             = no
default_md         = sha256
req_extensions     = req_ext
distinguished_name = dn

[ dn ]
C  = NL
ST = Noord-Holland
L  = Amsterdam
O  = Contoso
CN = $DOMAIN

[ req_ext ]
subjectAltName = @alt_names

[ alt_names ]
DNS.1 = $DOMAIN
DNS.2 = api.$DOMAIN
EOL

# Generate private key and CSR
openssl req -new -nodes -out $CSR_FILE -newkey rsa:2048 -keyout $KEY_FILE -config $CONFIG_FILE

# Generate self-signed certificate
openssl x509 -req -in $CSR_FILE -signkey $KEY_FILE -out $CRT_FILE -days $DAYS_VALID -extensions req_ext -extfile $CONFIG_FILE

# Create PFX file
openssl pkcs12 -export -out $PFX_FILE -inkey $KEY_FILE -in $CRT_FILE -passout pass:""

echo "Certificate generated:"
echo " - Private Key: $KEY_FILE"
echo " - Certificate: $CRT_FILE"