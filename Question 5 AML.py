import pandas as pd
from openpyxl import Workbook
from openpyxl.styles import Font, Border, Side, Alignment, numbers, Protection
from openpyxl.worksheet.datavalidation import DataValidation
from datetime import datetime



#Load source data
source_file = r"C:\Users\user\Downloads\Technical assignment\Test Submission\question 1 and 2.csv"
#Replacing Null values for sorting
df = pd.read_csv(source_file).fillna(0)

#Extracting top 50 players by withdrawal amounts
columns = ["userID", "Gender", "DateOfBirth","Country", "playing_date", 
            "wagers", "winnings", "successful_deposits","successful_withdrawals"]

top50 = df[columns].sort_values(by="successful_withdrawals", ascending=False).head(50)

#Converting date of birth to age
top50['DateOfBirth'] = pd.to_datetime(top50['DateOfBirth'], errors='coerce')

today = pd.to_datetime('today')
top50['Age'] = (today - top50['DateOfBirth']).dt.days // 365

#Create extract dump file
wb = Workbook()
ws = wb.active
ws.title = "AML Review"

#Style definitions
header_font = Font(bold=True, size=12)
thin_border = Border(left=Side(style="thin"), right=Side(style="thin"),
                     top=Side(style="thin"), bottom=Side(style="thin"))

for col_num, col_name in enumerate(columns, 1):
    cell = ws.cell(row=1, column=col_num, value=col_name)
    cell.font = header_font
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.border = thin_border
    ws.column_dimensions[cell.column_letter].width = 20  # Adjust width

#Writing in Data
for r_idx, row in enumerate(top50.itertuples(index=False), 2):
    ws.cell(r_idx, 1, row.playing_date).number_format = 'yyyy-mm-dd'                    #Date
    ws.cell(r_idx, 2, row.userID).number_format = '@'                                   #Text
    ws.cell(r_idx, 3, row.Gender).number_format = '@'                                   #Text
    ws.cell(r_idx, 4, row.Age).number_format = '0'                                      #Number
    ws.cell(r_idx, 5, row.Country).number_format = '@'                                  #Text
    ws.cell(r_idx, 6, row.wagers).number_format = '0.00'                                #Number
    ws.cell(r_idx, 7, row.winnings).number_format = '0.00'                              #Number
    ws.cell(r_idx, 8, row.successful_deposits).number_format = '0.00'                   #Number
    ws.cell(r_idx, 9, row.successful_withdrawals).number_format = '0.00'                #Number
    ws.cell(r_idx, 10, "").number_format = '@'                                          #Dropdown
    ws.cell(r_idx, 11, "").number_format = '@'                                          #Dropdown
    ws.cell(r_idx, 12, "").number_format = '@'                                          #Dropdown

#Matching column names to dictionary
dictionary_columns = [
    "Activity Date", "Player ID", "Gender", "Age", "Country",
    "Wager Amount", "Winning Amount", "Deposit Amount", "Withdrawal Amount",
    "Review Status", "Decision", "Comment"
    ]

for col_num, col_name in enumerate(dictionary_columns, 1):
    cell = ws.cell(row=1, column=col_num, value=col_name)
    cell.font = header_font
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.border = thin_border
    ws.column_dimensions[cell.column_letter].width = 20

#Data Validations
review_status_dv = DataValidation(type="list",
                                  formula1='"To be reviewed,Review in Progress,Review Completed"',
                                  allow_blank=True)
decision_dv = DataValidation(type="list",
                             formula1='"No Action required,Operator Review needed,Account Freeze requested"',
                             allow_blank=True)

ws.add_data_validation(review_status_dv)
ws.add_data_validation(decision_dv)

#Dropdown formating
review_status_dv.add(f"J2:J{len(top50)+1}")
decision_dv.add(f"K2:K{len(top50)+1}")

#Lock all cells
for row in ws.iter_rows(min_row=1, max_row=len(top50)+1, min_col=1, max_col=12):
    for cell in row:
        cell.protection = Protection(locked=True)

#Unlock drop down comment columns
for row in ws.iter_rows(min_row=2, max_row=len(top50)+1, min_col=10, max_col=12):
    for cell in row:
        cell.protection = Protection(locked=False)

ws.protection.sheet = True

#Save Excel file
output_file = r"C:\Users\user\Downloads\Technical assignment\Test Submission\AML_Player_Review.xlsx"
wb.save(output_file)

print(f"Data Extract complete: {output_file}")
