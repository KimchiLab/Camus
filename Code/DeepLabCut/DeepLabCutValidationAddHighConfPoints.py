# %% Load necessary libraries
import os
import pandas as pd
from pathlib import Path
import shutil

# %%# Define the folder path
folder_path = r"\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\OpBox-S-2025-06-24\SampleResults"

# Get list of files ending with _validation.csv
validation_files = [f for f in os.listdir(folder_path) if f.endswith('_validation.csv')]

# %% Load each file one by one
for i_file, file_name in enumerate(validation_files):
    file_path = os.path.join(folder_path, file_name)

    # Extract the base filename (before DLC_)
    base_name = file_name.split('DLC_')[0]
    # Make sure only 1 validation file per base name
    assert sum(1 for f in validation_files if f.startswith(base_name)) == 1
    
    # Extract the base filename (including DLC_)
    dlc_name = file_name.split('_validation')[0]
    print(f"  Base name: {base_name}, DLC name: {dlc_name}")

    # Define the path to the collected data file
    output_data_file = os.path.join(folder_path, "labeled-data", f"{base_name}", "CollectedData_S.csv")
    validated_output_data_file = os.path.join(folder_path, "labeled-data", f"{base_name}", "ValidatedData_S.csv")
    # Check if validated data file exists, if not copy from output data file
    if not os.path.exists(validated_output_data_file):
        shutil.copy2(output_data_file, validated_output_data_file)
        print(f"  Copied {output_data_file} to {validated_output_data_file}")

    # Load the collected/previously validated data
    # df_output = pd.read_csv(output_data_file, skiprows=[0, 2], header=0)
    df_output = pd.read_csv(validated_output_data_file, header=None)
    print(f"  Loaded validated collected data from: {validated_output_data_file}")

    # Load previous inference data
    previous_inference_file = os.path.join(folder_path, f"{dlc_name}.csv")
    df_previous_instance = pd.read_csv(previous_inference_file, skiprows=[0, 2], header=0)
    print(f"  Loaded previous inference data from: {previous_inference_file}")

    # Go through each row in output_data starting with row 4 (index 3)
    for i_row in range(3, len(df_output)):
        row = df_output.iloc[i_row]
        frame_num = row.iloc[2]  # Assuming third column contains the frame number
        # convert string from img000123.png to int 123
        if isinstance(frame_num, str) and frame_num.startswith('img') and frame_num.endswith('.png'):
            frame_num = int(frame_num[3:-4])
        # Find matching frame row in df_previous_instance
        matching_row_prev_instance = df_previous_instance[df_previous_instance.iloc[:, 0] == frame_num]

        # Check every other column starting with the 4th column (index 3): x data
        for col_idx in range(3, len(row), 2):
            if pd.isna(row.iloc[col_idx]) or row.iloc[col_idx] == '':  # Check if x data is empty
                keypoint_name = df_output.iloc[1, col_idx]  # Get keypoint name from row 2
                df_prev_y_col_name = keypoint_name + '.1'
                df_prev_confidence_col_name = keypoint_name + '.2'
                confidence_value = matching_row_prev_instance[df_prev_confidence_col_name].iloc[0]
                if confidence_value > 0.99:
                    # Find the column index where row 2 = keypoint_name and row 3 = "x"
                    x_mask = (df_output.iloc[1] == keypoint_name) & (df_output.iloc[2] == "x")
                    df_out_x_col_idx = df_output.columns[x_mask].tolist()[0] if x_mask.any() else None
                    df_out_y_col_idx = df_out_x_col_idx + 1  # y column is next to x column
                    df_output.at[i_row, df_out_x_col_idx] = matching_row_prev_instance[keypoint_name].iloc[0]
                    df_output.at[i_row, df_out_y_col_idx] = matching_row_prev_instance[df_prev_y_col_name].iloc[0]

    # Save the updated collected data to a new file
    df_output.to_csv(output_data_file, index=False, header=False)

# %% Copy CollectedData_S.csv to different folder for each base_name
for i_file, file_name in enumerate(validation_files):
    file_path = os.path.join(folder_path, file_name)

    # Extract the base filename (before DLC_)
    base_name = file_name.split('DLC_')[0]
    # Make sure only 1 validation file per base name
    assert sum(1 for f in validation_files if f.startswith(base_name)) == 1
    print(f"  Base name: {base_name}")

    # Define the path to the collected data file
    dir_parent = folder_path.split('\\SampleResults')[0]
    source_data_file = os.path.join(folder_path, "labeled-data", f"{base_name}", "CollectedData_S.csv")
    target_data_file = os.path.join(dir_parent, "labeled-data", f"{base_name}", "CollectedData_S.csv")
    
    # Copy the source file to target file
    Path(target_data_file).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source_data_file, target_data_file)
    print(f"  Copied {source_data_file} to {target_data_file}")


# %%
