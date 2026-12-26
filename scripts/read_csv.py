import csv
from decimal import Decimal , InvalidOperation
from datetime import datetime
valid_statuses = ["SUCCESS", "PENDING", "FAILED"]
valid_records = []
rejected_records = []
rejected_fieldnames = [
    "transaction_id",
    "rejection_reason",
    "original_record"
]
valid_fieldnames = [
    "transaction_id",
    "amount",
    "payment_status",
    "payment_date",
    "source"
]

with open("data/transactions.csv","r") as file:
  reader = csv.DictReader(file)

  for row in reader:
    if row["source"].strip() not in ["INTERNAL", "GATEWAY"]:
      print(f"INVALID_SOURCE:{row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "INVALID_SOURCE"
      })
      continue
    if row["transaction_id"].strip() == "":
      print(f"MISSING_TRANSACTION_ID:{row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "MISSING_TRANSACTION_ID"
      })
      continue
    if row["amount"].strip() == "":
      print(f"MISSING_AMOUNT:{row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "MISSING_AMOUNT"
      })
      continue
    if row["payment_status"].strip() not in valid_statuses:
      print(f"INVALID_PAYMENT_STATUS:{row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "INVALID_PAYMENT_STATUS"
      })
      continue
    if row["payment_date"].strip() == "":
      print(f"MISSING_DATE:{row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "MISSING_DATE"
      })
      continue
    try:
        payment_date = datetime.strptime(row["payment_date"].strip(), "%Y-%m-%d").date()
    except ValueError:
      print(f"INVALID_DATE:{row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "INVALID_DATE"
      })
      continue
    
    try:
      amount = Decimal(row["amount"].strip())
    except InvalidOperation:
      print(f"Invalid amount for row: {row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "INVALID_AMOUNT"
      })
      continue
    if amount <= 0:
      print(f"INVALID_AMOUNT: {row}")
      rejected_records.append({
        "transaction": row,
        "rejection_reason": "INVALID_AMOUNT"
      })
      continue
    decimal_places = max(0, -amount.as_tuple().exponent)

    if decimal_places > 2:
        print(f"INVALID_AMOUNT_PRECISION: {row}")
        rejected_records.append({
          "transaction": row,
          "rejection_reason": "INVALID_AMOUNT_PRECISION"
        })   
        continue
    row["amount"] = amount
    row["payment_date"] = payment_date
    row["transaction_id"] = row["transaction_id"].strip()
    row["payment_status"] = row["payment_status"].strip()
    row["source"] = row["source"].strip()
    valid_records.append(row)

  print("Valid records:", len(valid_records))
  print("Rejected records:", len(rejected_records))

  for record in valid_records:
    print(record)
  print("\nREJECTED RECORDS:")
  for record in rejected_records:
    print(record)
with open("data/rejected_transactions.csv", "w", newline="") as file:
    writer = csv.DictWriter(file, fieldnames=rejected_fieldnames)
    writer.writeheader()
    for record in rejected_records:
      writer.writerow({
        "transaction_id": record["transaction"]["transaction_id"],
        "rejection_reason": record["rejection_reason"],
        "original_record": str(record["transaction"])
      })
with open("data/valid_transactions.csv", "w", newline="") as file:
  writer = csv.DictWriter(file, fieldnames=valid_fieldnames)
  writer.writeheader()
  for record in valid_records:
    writer.writerow(record)