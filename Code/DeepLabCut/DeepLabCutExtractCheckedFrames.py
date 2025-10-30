# %% Load necessary libraries
import os
import pandas as pd
from pathlib import Path
import cv2
import shutil

# %%# Define the folder path
folder_path = r"\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\OpBox-S-2025-06-24\SampleResults"

# Get list of files ending with _validation.csv
validation_files = [f for f in os.listdir(folder_path) if f.endswith('_validation.csv')]

# %% Load each file one by one
for i_file, file_name in enumerate(validation_files):
    file_path = os.path.join(folder_path, file_name)
    df = pd.read_csv(file_path)
    print(f"Loaded ({i_file + 1}/{len(validation_files)}): {file_name}")
    # Process the dataframe here

    # Extract the base filename (before DLC_)
    base_name = file_name.split('DLC_')[0]
    
    # Find matching .avi file
    avi_files = [f for f in os.listdir(folder_path) if f.startswith(base_name) and f.endswith('.avi')]
    
    if avi_files:
        avi_file = avi_files[0]
        avi_path = os.path.join(folder_path, avi_file)
        print(f"  Matched AVI: {avi_file}")

        # make a list of frames that are necessary to extract by looking at the unique values in the first column of df
        frame_numbers = df.iloc[:, 0].unique().tolist()
        # print(f"  Frame numbers to extract: {frame_numbers}")

        # Extract frames from the AVI file

        # Create output folder for extracted frames
        output_folder = os.path.join(folder_path, 'labeled-data', f"{base_name}")
        os.makedirs(output_folder, exist_ok=True)

        # Copy prior labeled-data csv file to the new folder if it exists
        prior_label_data_path = folder_path.replace('\\SampleResults', '').rstrip(os.sep)
        prior_csv_path = os.path.join(prior_label_data_path, 'labeled-data', f"{base_name}", "CollectedData_S.csv")
        if os.path.exists(prior_csv_path):
            shutil.copy2(prior_csv_path, output_folder)
            print(f"  Copied prior label data to: {output_folder}")
            # Load the prior labeled data csv file
            prior_df = pd.read_csv(prior_csv_path, header=None)
            print(f"    Prior labeled data has {len(prior_df)} rows.")

        # Open the video file
        cap = cv2.VideoCapture(avi_path)

        flag_overwrite = True  # Set to True to overwrite existing frames
        # Extract each frame
        for i_frame, frame_num in enumerate(frame_numbers):
            imgname = f"img{frame_num:06d}.png"
            output_path = os.path.join(output_folder, imgname)

            # Check if prior_df has a row where the 3rd column matches imgname
            if 'prior_df' in locals():
                matching_output_row = prior_df[prior_df.iloc[:, 2] == imgname]
                if matching_output_row.empty:
                    # Create a new row that is empty except for the first 3 columns
                    # column 1 and 2 should have the same values as the last row of the prior_df
                    new_row = [None] * len(prior_df.columns)
                    new_row[0] = prior_df.iloc[-1, 0]
                    new_row[1] = prior_df.iloc[-1, 1]
                    new_row[2] = imgname
                    prior_df.loc[len(prior_df)] = new_row
                    matching_output_row = prior_df.iloc[[-1]]

                # Update data in matching_output_row
                matching_valid_rows = df[(df.iloc[:, 0] == frame_num) & (df['validation_result'] == 1)]
                for _, valid_row in matching_valid_rows.iterrows():
                    bodypart_name = valid_row.iloc[1]  # Get bodypart name from 2nd column
                    x_value = valid_row.iloc[2]  # Get x value from 3rd column
                    y_value = valid_row.iloc[3]  # Get y value from 4th column

                    # Find the column in prior_df where row 2 matches bodypart and row 3 is 'x'
                    for col_idx in range(len(prior_df.columns)):
                        if (prior_df.iloc[1, col_idx] == bodypart_name and 
                            prior_df.iloc[2, col_idx] == 'x'):
                            # Update the matching_output_row at this column
                            prior_df.loc[matching_output_row.index[0], col_idx] = x_value
                            if prior_df.iloc[2, col_idx+1] == 'y':
                                prior_df.loc[matching_output_row.index[0], col_idx+1] = y_value
                                break
                            else: 
                                print(f"Warning: Expected 'y' column next to 'x' for bodypart {bodypart_name}")
                                break
                # save/overwrite the prior csv file
                prior_df.to_csv(os.path.join(output_folder, "CollectedData_S.csv"), header=False, index=False)

            mod_step = max(1, len(frame_numbers) * 0.1 // 1)  # Print progress every % of total frames
            if os.path.exists(output_path) and flag_overwrite == False:
                continue
            else:
                cap.set(cv2.CAP_PROP_POS_FRAMES, frame_num)
                ret, frame = cap.read()
                
                if ret:
                    cv2.imwrite(output_path, frame)
                    if i_frame % mod_step == 0:
                        print(f"    Extracted frame {frame_num} ({i_frame + 1}/{len(frame_numbers)})")
                else:
                    print(f"    Failed to extract frame {frame_num} ({i_frame + 1}/{len(frame_numbers)})")

        cap.release()
        print(f"  Frames saved to: {output_folder}")

    else:
        print(f"  No matching AVI file found for {base_name}")
# %%
