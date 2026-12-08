#!/usr/bin/env python3
"""
Script de integração Wazuh -> TheHive
Envia alertas do Wazuh como casos no TheHive

Instalação:
1. Copiar para /var/ossec/integrations/custom-thehive.py
2. chmod 750 /var/ossec/integrations/custom-thehive.py
3. chown root:wazuh /var/ossec/integrations/custom-thehive.py
4. Configurar em ossec.conf
"""

import json
import sys
import os
import requests
from datetime import datetime
import hashlib

# Configurações do TheHive
THEHIVE_URL = "http://thehive:9000"
THEHIVE_API_KEY = "YOUR_THEHIVE_API_KEY_HERE"  # Substituir após criar no TheHive

# Configurações
MIN_ALERT_LEVEL = 10  # Apenas alertas de nível 10 ou superior
DEBUG = True

def debug(msg):
    """Log de debug"""
    if DEBUG:
        with open("/var/ossec/logs/integrations.log", "a") as f:
            f.write(f"{datetime.now().isoformat()} - {msg}\n")

def extract_observables(alert_data):
    """
    Extrai observáveis (IPs, domínios, hashes, etc.) do alerta
    """
    observables = []
    
    # IP de origem
    if 'data' in alert_data and 'srcip' in alert_data['data']:
        observables.append({
            "dataType": "ip",
            "data": alert_data['data']['srcip'],
            "tags": ["source", "attacker"],
            "message": "Source IP from Wazuh alert"
        })
    
    # IP de destino
    if 'data' in alert_data and 'dstip' in alert_data['data']:
        observables.append({
            "dataType": "ip",
            "data": alert_data['data']['dstip'],
            "tags": ["destination", "target"],
            "message": "Destination IP from Wazuh alert"
        })
    
    # Domínio
    if 'data' in alert_data and 'domain' in alert_data['data']:
        observables.append({
            "dataType": "domain",
            "data": alert_data['data']['domain'],
            "tags": ["domain"],
            "message": "Domain from Wazuh alert"
        })
    
    # Hash MD5
    if 'data' in alert_data and 'md5' in alert_data['data']:
        observables.append({
            "dataType": "hash",
            "data": alert_data['data']['md5'],
            "tags": ["md5"],
            "message": "MD5 hash from Wazuh alert"
        })
    
    # Hash SHA1
    if 'data' in alert_data and 'sha1' in alert_data['data']:
        observables.append({
            "dataType": "hash",
            "data": alert_data['data']['sha1'],
            "tags": ["sha1"],
            "message": "SHA1 hash from Wazuh alert"
        })
    
    # Hash SHA256
    if 'data' in alert_data and 'sha256' in alert_data['data']:
        observables.append({
            "dataType": "hash",
            "data": alert_data['data']['sha256'],
            "tags": ["sha256"],
            "message": "SHA256 hash from Wazuh alert"
        })
    
    # URL
    if 'data' in alert_data and 'url' in alert_data['data']:
        observables.append({
            "dataType": "url",
            "data": alert_data['data']['url'],
            "tags": ["url"],
            "message": "URL from Wazuh alert"
        })
    
    # Usuário
    if 'data' in alert_data and 'srcuser' in alert_data['data']:
        observables.append({
            "dataType": "other",
            "data": alert_data['data']['srcuser'],
            "tags": ["username"],
            "message": "Username from Wazuh alert"
        })
    
    # Arquivo
    if 'data' in alert_data and 'filename' in alert_data['data']:
        observables.append({
            "dataType": "filename",
            "data": alert_data['data']['filename'],
            "tags": ["file"],
            "message": "Filename from Wazuh alert"
        })
    
    return observables

def get_severity(level):
    """
    Converte nível do Wazuh para severidade do TheHive
    1 = Low, 2 = Medium, 3 = High, 4 = Critical
    """
    if level <= 5:
        return 1  # Low
    elif level <= 9:
        return 2  # Medium
    elif level <= 12:
        return 3  # High
    else:
        return 4  # Critical

def get_tlp(severity):
    """
    Define TLP (Traffic Light Protocol) baseado na severidade
    0 = White, 1 = Green, 2 = Amber, 3 = Red
    """
    if severity == 1:
        return 1  # Green
    elif severity == 2:
        return 2  # Amber
    elif severity >= 3:
        return 3  # Red
    return 1

def create_thehive_case(alert_data):
    """
    Cria um caso no TheHive a partir do alerta do Wazuh
    """
    rule = alert_data.get('rule', {})
    agent = alert_data.get('agent', {})
    data = alert_data.get('data', {})
    
    # Informações do alerta
    rule_id = rule.get('id', 'Unknown')
    rule_level = rule.get('level', 0)
    rule_description = rule.get('description', 'Unknown')
    agent_name = agent.get('name', 'Unknown')
    agent_ip = agent.get('ip', 'Unknown')
    timestamp = alert_data.get('timestamp', datetime.now().isoformat())
    
    # Criar título do caso
    title = f"Wazuh Alert {rule_id}: {rule_description}"
    
    # Criar descrição detalhada
    description = f"""
# Wazuh Alert Details

**Rule ID:** {rule_id}
**Rule Level:** {rule_level}
**Description:** {rule_description}

## Agent Information
- **Agent Name:** {agent_name}
- **Agent IP:** {agent_ip}

## Alert Timestamp
{timestamp}

## Alert Data
```json
{json.dumps(data, indent=2)}
```

## Full Alert
```json
{json.dumps(alert_data, indent=2)}
```
    """
    
    # MITRE ATT&CK
    mitre_tactics = []
    if 'mitre' in rule:
        mitre = rule['mitre']
        if 'id' in mitre:
            mitre_tactics = mitre['id'] if isinstance(mitre['id'], list) else [mitre['id']]
    
    # Extrair observáveis
    observables = extract_observables(alert_data)
    
    # Severidade e TLP
    severity = get_severity(rule_level)
    tlp = get_tlp(severity)
    
    # Criar caso
    case_data = {
        "title": title,
        "description": description,
        "severity": severity,
        "tlp": tlp,
        "pap": 2,  # PAP:AMBER
        "tags": [
            "wazuh",
            f"rule:{rule_id}",
            f"level:{rule_level}",
            f"agent:{agent_name}"
        ] + mitre_tactics,
        "flag": False,
        "startDate": int(datetime.now().timestamp() * 1000),
        "customFields": {
            "wazuh-rule-id": {
                "string": str(rule_id)
            },
            "wazuh-rule-level": {
                "integer": rule_level
            },
            "wazuh-agent": {
                "string": agent_name
            }
        }
    }
    
    # Headers para API
    headers = {
        "Authorization": f"Bearer {THEHIVE_API_KEY}",
        "Content-Type": "application/json"
    }
    
    try:
        # Criar caso
        debug(f"Creating case in TheHive: {title}")
        response = requests.post(
            f"{THEHIVE_URL}/api/v1/case",
            headers=headers,
            json=case_data,
            verify=False,
            timeout=10
        )
        
        if response.status_code == 201:
            case_id = response.json().get('_id')
            debug(f"Case created successfully: {case_id}")
            
            # Adicionar observáveis ao caso
            if observables:
                for obs in observables:
                    obs_response = requests.post(
                        f"{THEHIVE_URL}/api/v1/case/{case_id}/observable",
                        headers=headers,
                        json=obs,
                        verify=False,
                        timeout=10
                    )
                    if obs_response.status_code == 201:
                        debug(f"Observable added: {obs['dataType']} - {obs['data']}")
                    else:
                        debug(f"Failed to add observable: {obs_response.status_code}")
            
            return True
        else:
            debug(f"Failed to create case: {response.status_code} - {response.text}")
            return False
            
    except Exception as e:
        debug(f"Error creating case: {str(e)}")
        return False

def main():
    """
    Main function - recebe alerta do Wazuh via stdin
    """
    # Ler alerta do stdin
    input_str = sys.stdin.read()
    
    try:
        # Parse JSON
        alert = json.loads(input_str)
        
        # Verificar nível do alerta
        rule_level = alert.get('rule', {}).get('level', 0)
        
        if rule_level < MIN_ALERT_LEVEL:
            debug(f"Alert level {rule_level} below threshold {MIN_ALERT_LEVEL}, skipping")
            sys.exit(0)
        
        # Criar caso no TheHive
        success = create_thehive_case(alert)
        
        if success:
            debug("Alert successfully sent to TheHive")
            sys.exit(0)
        else:
            debug("Failed to send alert to TheHive")
            sys.exit(1)
            
    except json.JSONDecodeError as e:
        debug(f"JSON decode error: {str(e)}")
        sys.exit(1)
    except Exception as e:
        debug(f"Unexpected error: {str(e)}")
        sys.exit(1)

if __name__ == "__main__":
    main()
