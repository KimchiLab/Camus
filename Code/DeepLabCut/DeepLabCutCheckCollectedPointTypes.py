# %% Load libraries
import os
import pandas as pd

# %% Define the folder where data is collected
data_folder = r"\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\OpBox-S-2025-06-24\training-datasets\iteration-0\UnaugmentedDataSet_OpBoxJun24"

# define the data file
data_file = os.path.join(data_folder, "CollectedData_S.csv")

# %% load the data file as a dataframe
df = pd.read_csv(data_file, skiprows=[0, 2], header=0)
print(f"Data loaded from {data_file} with shape {df.shape}")

# %%
# Count non-NaN values in every other column starting from the 4th column (index 3)
for i in range(3, len(df.columns), 2):
    col_name = df.columns[i]
    non_nan_count = df[col_name].notna().sum()
    print(f"{col_name}: {non_nan_count}")



# %% Load pickle files
import pickle

# Define the path to your pickle file
file_path = os.path.join(data_folder, "Documentation_data-OpBox_95shuffle11.pickle")

try:
    # Open the file in binary read mode ('rb')
    with open(file_path, 'rb') as file:
        # Load the data from the pickle file
        data = pickle.load(file)

    # Now 'data' contains the deserialized Python object(s)
    print("Data successfully loaded from the pickle file:")
    print(data)

except FileNotFoundError:
    print(f"Error: The file '{file_path}' was not found.")
except Exception as e:
    print(f"An error occurred while loading the pickle file: {e}")



# %% Add points with high confidence to the collected data
 