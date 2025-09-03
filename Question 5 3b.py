import pandas as pd
from openpyxl import load_workbook
from openpyxl.styles import PatternFill

#Import file
source_file = r"C:\Users\user\Downloads\Technical assignment\Test Submission\AML_Player_Review.xlsx"
df_source = pd.read_excel(source_file)

#Create a replica
replica_file = r"C:\Users\user\Downloads\Technical assignment\Test Submission\AML_Player_Review_Replica.csv"
df_source.to_csv(replica_file, index=False)

df = pd.read_csv(replica_file)

#Validate that all columns are present and no additional columns are added
expected_columns = [
    "Activity Date", "Player ID", "Gender", "Age", "Country",
    "Wager Amount", "Winning Amount", "Deposit Amount", "Withdrawal Amount",
    "Review Status", "Decision", "Comment"
]

missing_cols = [col for col in expected_columns if col not in df.columns]
extra_cols = [col for col in df.columns if col not in expected_columns]

if missing_cols:
    print("Missing columns:", missing_cols)
if extra_cols:
    print("Unexpected columns:", extra_cols)

#Validate dropdown values
valid_review_status = ["To be reviewed", "Review in Progress", "Review Completed"]
valid_decision = ["No Action required", "Operator Review needed", "Account Freeze requested"]

#Flag invalid rows
df['Validation_Flag'] = ''

# Remove leading/trailing spaces for dropdown columns
df['Review Status'] = df['Review Status'].astype(str).str.strip()
df['Decision'] = df['Decision'].astype(str).str.strip()

for i, row in df.iterrows():
    flags = []
    if row['Review Status'] not in valid_review_status and row['Review Status'] != 'nan':
        flags.append('Invalid Review Status')
    if row['Decision'] not in valid_decision and row['Decision'] != 'nan':
        flags.append('Invalid Decision')
    if flags:
        df.at[i, 'Validation_Flag'] = ', '.join(flags)


#Fill invalid cells with Red
wb = load_workbook(source_file)
ws = wb.active
red_fill = PatternFill(start_color="FFFF0000", end_color="FFFF0000", fill_type="solid")

for row_idx, row in enumerate(df.itertuples(index=False, name=None), 2):
    if row[-1]: 
        for col_idx in range(1, len(row) - 1):
            ws.cell(row=row_idx, column=col_idx).fill = red_fill

#Save the colored Excel
highlighted_excel_file = r"C:\Users\user\Downloads\Technical assignment\Test Submission\AML_Player_Review_Validated.xlsx"
wb.save(highlighted_excel_file)
print(f"Validated data extracted: {highlighted_excel_file}")
