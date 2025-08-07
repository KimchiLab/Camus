import pandas as pd
import os
import glob
import matplotlib.pyplot as plt

# %% Find the first csv file in the specified folder and read it
# folder_path = r"\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\OpBox-S-2025-06-24\SampleResults"
folder_path = r"c:\Temp\Dlc"
# Get all CSV files in the folder
csv_files = glob.glob(os.path.join(folder_path, "*.csv"))

if not csv_files:
    print("No CSV files found in the specified folder.")

# Read the first CSV file
first_csv = csv_files[0]
print(f"Reading: {first_csv}")
print("Starting to read the first CSV file...")
df = pd.read_csv(first_csv, header=[1, 2], nrows=10000)

if df is not None:
    print(f"Shape: {df.shape}")
    print(df.head())

# %% Extract all likelihood columns
likelihood_columns = [col for col in df.columns if 'likelihood' in col[1].lower()]

if likelihood_columns:
    # Calculate number of subplots needed
    num_cols = len(likelihood_columns)
    cols = 3  # Number of columns in subplot grid
    rows = (num_cols + cols - 1) // cols  # Calculate rows needed
    
    fig, axes = plt.subplots(rows, cols, figsize=(15, 5*rows))
    if rows == 1:
        axes = [axes] if num_cols == 1 else axes
    else:
        axes = axes.flatten()
    
    for i, col in enumerate(likelihood_columns):
        likelihood_values = df[col].dropna().values
        axes[i].hist(likelihood_values, bins=30, alpha=0.7, edgecolor='black')
        axes[i].set_xlabel('')
        axes[i].set_ylabel('Frequency')
        axes[i].set_title(f'Distribution of {col[0]} - {col[1]}')
        axes[i].grid(True, alpha=0.3)
        axes[i].set_xlim(0, 1)
    
    # Hide unused subplots
    for i in range(num_cols, len(axes)):
        axes[i].set_visible(False)
    
    plt.tight_layout()
    plt.show()
        
else:
    print("No likelihood columns found in the data.")

# %% Create GUI to go through each frame and check labels

