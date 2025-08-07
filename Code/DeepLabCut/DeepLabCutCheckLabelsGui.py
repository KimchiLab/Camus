import pandas as pd
import os
import glob
import tkinter as tk
from tkinter import ttk, messagebox, filedialog
import cv2
from PIL import Image, ImageTk
import numpy as np
import matplotlib.pyplot as plt
import json
from datetime import datetime

# %% Create GUI to go through each frame and check labels
class FrameLabelChecker:
    def __init__(self, folder_path, csv_file):
        self.folder_path = folder_path
        self.csv_file = csv_file
        self.current_frame = 0
        self.current_point_index = 0
        self.video_files = []
        self.current_video = None
        self.cap = None
        self.df = None
        self.results = {}  # Changed to dict to store per-point results
        self.current_frame_points = []
        
        # Load video files
        csv_base = os.path.splitext(csv_file)[0].split('DLC_')[0]
        video_extensions = ['.mp4', '.avi']
        for ext in video_extensions:
            self.video_files.extend(glob.glob(os.path.join(folder_path, f"{csv_base}{ext}")))

        if not self.video_files:
            messagebox.showerror("Error", "No video files found in the specified folder.")
            return
        
        # Load Deeplabcut CSV data
        self.df = pd.read_csv(os.path.join(folder_path, csv_file), header=[1, 2], keep_default_na=False)
        self.df.columns = pd.MultiIndex.from_tuples(self.df.columns, names=['bodyparts', 'coords'])

        # Load Validation data
        self.validation_filename = os.path.join(folder_path, f"{os.path.splitext(csv_file)[0].split('.csv')[0]}_validation.csv")
        self.load_results()  # Load existing results if available
        # self.df_validation = pd.read_csv(self.validation_filename)

        # Setup GUI
        self.setup_gui()
        self.load_video(0)
        self.load_frame_points()
        self.show_frame()
    
    def setup_gui(self):
        self.root = tk.Tk()
        self.root.title("DeepLabCut Label Checker - Point by Point")
        self.root.geometry("1200x800")
        
        # Video display
        self.canvas = tk.Canvas(self.root, width=800, height=600, bg='black')
        self.canvas.pack(side=tk.LEFT, padx=10, pady=10)
        
        # Control panel
        control_frame = tk.Frame(self.root)
        control_frame.pack(side=tk.RIGHT, padx=10, pady=10, fill=tk.Y)
        
        # Frame and point info
        self.frame_info = tk.Label(control_frame, text="Frame: 0", font=("Arial", 12))
        self.frame_info.pack(pady=5)
        
        self.point_info = tk.Label(control_frame, text="Point: 0/0", font=("Arial", 12))
        self.point_info.pack(pady=5)
        
        self.current_point_label = tk.Label(control_frame, text="", font=("Arial", 14, "bold"), fg="blue")
        self.current_point_label.pack(pady=5)
        
        # Navigation buttons
        nav_frame = tk.Frame(control_frame)
        nav_frame.pack(pady=10)
        
        tk.Button(nav_frame, text="Previous Point", command=self.prev_point).pack(pady=2)
        tk.Button(nav_frame, text="Next Point", command=self.next_point).pack(pady=2)
        
        nav_frame2 = tk.Frame(control_frame)
        nav_frame2.pack(pady=10)
        
        tk.Button(nav_frame2, text="Previous Frame", command=self.prev_frame).pack(pady=2)
        tk.Button(nav_frame2, text="Next Frame", command=self.next_frame).pack(pady=2)
        
        # Current point validation
        validation_frame = tk.Frame(control_frame)
        validation_frame.pack(pady=20)
        
        tk.Label(validation_frame, text="Is this point accurate?", font=("Arial", 12, "bold")).pack(pady=5)
        
        button_frame = tk.Frame(validation_frame)
        button_frame.pack(pady=10)
        
        tk.Button(button_frame, text="Yes (Y)", command=self.mark_point_accurate, 
                 bg="green", fg="white", font=("Arial", 14), width=8).pack(side=tk.LEFT, padx=5)
        tk.Button(button_frame, text="No (N)", command=self.mark_point_inaccurate, 
                 bg="red", fg="white", font=("Arial", 14), width=8).pack(side=tk.LEFT, padx=5)
        tk.Button(button_frame, text="Skip (S)", command=self.skip_point, 
                 bg="orange", fg="white", font=("Arial", 14), width=8).pack(side=tk.LEFT, padx=5)
        
        # Save button
        save_frame = tk.Frame(control_frame)
        save_frame.pack(pady=10)
        
        tk.Button(save_frame, text="Save Results", command=self.save_results, 
                 bg="blue", fg="white", font=("Arial", 12), width=15).pack(pady=5)
        tk.Button(save_frame, text="Load Results", command=self.load_results, 
                 bg="purple", fg="white", font=("Arial", 12), width=15).pack(pady=5)
        
        # All points display
        results_frame = tk.Frame(control_frame)
        results_frame.pack(pady=20, fill=tk.BOTH, expand=True)
        
        tk.Label(results_frame, text="All Points (likelihood screened):", font=("Arial", 10, "bold")).pack()
        # Display all points, not just likelihood screened ###
        
        self.points_text = tk.Text(results_frame, height=15, width=50, font=("Arial", 9))
        scrollbar = tk.Scrollbar(results_frame, orient="vertical", command=self.points_text.yview)
        self.points_text.configure(yscrollcommand=scrollbar.set)
        self.points_text.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        scrollbar.pack(side=tk.RIGHT, fill=tk.Y)
        
        # Progress info
        self.progress_label = tk.Label(control_frame, text="", font=("Arial", 10))
        self.progress_label.pack(pady=5)
        
        # Bind keyboard events
        self.root.bind('<Key>', self.on_key_press)
        self.root.focus_set()
    
    def save_results(self):
        if not self.results:
            messagebox.showwarning("Warning", "No results to save!")
            return
        
        # Get base filename
        base_name = os.path.splitext(self.csv_file)[0]
        # timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        timestamp = datetime.now().strftime("%Y%m%d") # Just save date
        
        # Save as CSV
        # Convert results to DataFrame
        rows = []
        for frame_num, frame_results in self.results.items():
            for point_name, is_accurate in frame_results.items():
                # Get original coordinates and likelihood
                frame_points = self.get_frame_points(frame_num)
                point_data = next((p for p in frame_points if p[0] == point_name), None)
                
                if point_data:
                    rows.append({
                        'frame': frame_num,
                        'bodypart': point_name,
                        'x': point_data[1],
                        'y': point_data[2],
                        'likelihood': point_data[3],
                        'validation_result': 1 if is_accurate else 0
                    })
        
        results_df = pd.DataFrame(rows)
        results_df.to_csv(self.validation_filename, index=False)
        
        # # Save summary statistics
        # summary_filename = f"{base_name}_validation_summary_{timestamp}.txt"
        # summary_path = os.path.join(self.folder_path, summary_filename)
        
        # total_points = len(rows)
        # accurate_points = sum(1 for row in rows if row['validation_result'] == 'accurate')
        # inaccurate_points = total_points - accurate_points
        
        # with open(summary_path, 'w') as f:
        #     f.write(f"DeepLabCut Validation Results Summary\n")
        #     f.write(f"=====================================\n\n")
        #     f.write(f"CSV File: {self.csv_file}\n")
        #     f.write(f"Video Files: {', '.join([os.path.basename(vf) for vf in self.video_files])}\n")
        #     f.write(f"Validation Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n\n")
        #     f.write(f"Results:\n")
        #     f.write(f"--------\n")
        #     f.write(f"Total points reviewed: {total_points}\n")
        #     f.write(f"Accurate: {accurate_points}\n")
        #     f.write(f"Inaccurate: {inaccurate_points}\n")
        #     if total_points > 0:
        #         f.write(f"Accuracy rate: {accurate_points/total_points*100:.1f}%\n")
            
        #     # Per-bodypart breakdown
        #     f.write(f"\nPer-bodypart breakdown:\n")
        #     f.write(f"-----------------------\n")
        #     bodypart_stats = {}
        #     for row in rows:
        #         bp = row['bodypart']
        #         if bp not in bodypart_stats:
        #             bodypart_stats[bp] = {'accurate': 0, 'inaccurate': 0}
        #         bodypart_stats[bp][row['validation_result']] += 1
            
        #     for bodypart, stats in sorted(bodypart_stats.items()):
        #         total_bp = stats['accurate'] + stats['inaccurate']
        #         accuracy_bp = stats['accurate'] / total_bp * 100 if total_bp > 0 else 0
        #         f.write(f"{bodypart}: {stats['accurate']}/{total_bp} accurate ({accuracy_bp:.1f}%)\n")
        
        # messagebox.showinfo("Success", 
        #                    f"Results saved successfully!\n\n"
        #                    f"Files created:\n"
        #                    f"• {json_filename}\n"
        #                    f"• {csv_filename}\n"
        #                    f"• {summary_filename}")
    
    def load_results(self):
        try:
            # Try to load existing validation data if file exists
            if os.path.exists(self.validation_filename):
                existing_df = pd.read_csv(self.validation_filename)
                # Convert to the results dictionary format
                for _, row in existing_df.iterrows():
                    frame_num = int(row['frame'])
                    bodypart = row['bodypart']
                    validation_result = bool(row['validation_result'])
                    
                    if frame_num not in self.results:
                        self.results[frame_num] = {}
                    self.results[frame_num][bodypart] = validation_result
                
                self.show_frame()  # Refresh display
                # messagebox.showinfo("Success", "Existing validation results loaded successfully!")
            # else:
                # messagebox.showwarning("Warning", "No existing validation file found!")
        except Exception as e:
            messagebox.showerror("Error", f"Failed to load results: {str(e)}")
    
    def load_video(self, video_index):
        if self.cap:
            self.cap.release()
        
        self.current_video = self.video_files[video_index]
        self.cap = cv2.VideoCapture(self.current_video)
        self.current_frame = 0
        
        print(f"Loaded video: {os.path.basename(self.current_video)}")
    
    def load_frame_points(self):
        """Load points for the current frame"""
        self.current_frame_points = self.get_frame_points(self.current_frame)
        # Filter to only high-confidence points
        self.current_frame_points = [p for p in self.current_frame_points if (0.5 <= p[3] and p[3] <= 0.99)]
        self.current_point_index = 0
        
        # Initialize results for this frame if not exists
        if self.current_frame not in self.results:
            self.results[self.current_frame] = {}
    
    def show_frame(self):
        if not self.cap:
            return
        
        self.cap.set(cv2.CAP_PROP_POS_FRAMES, self.current_frame)
        ret, frame = self.cap.read()
        
        if not ret:
            messagebox.showerror("Error", "Failed to read frame from video, likely at end of video.")
            return
        
        # Convert frame to RGB
        frame_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        
        # Draw all points
        for i, (point_name, x, y, likelihood) in enumerate(self.current_frame_points):
            # Regular point
            # color = (27,158,119) if self.results[self.current_frame].get(point_name) == True else \
            #         (217,95,2) if self.results[self.current_frame].get(point_name) == False else \
            #         (117,112, 179)  # Green for accurate, red for inaccurate, gray for unreviewed
            # color_highlight = (231, 41,138) 
            color = (0, 200, 100) if self.results[self.current_frame].get(point_name) == True else \
                    (250, 100, 0) if self.results[self.current_frame].get(point_name) == False else \
                    (200, 150, 0)
            color_highlight = (200, 50, 255) 
            cv2.circle(frame_rgb, (int(x), int(y)), 2, color, 2)
            if i == self.current_point_index:
                # Highlight current point
                cv2.circle(frame_rgb, (int(x), int(y)), 3, color_highlight, 2)  # circle
                cv2.putText(frame_rgb, f"{point_name}", (int(x)+15, int(y)), 
                           cv2.FONT_HERSHEY_SIMPLEX, 0.4, color_highlight, 1)
            # else:
                # cv2.putText(frame_rgb, f"{point_name}", (int(x)+10, int(y)), 
                #            cv2.FONT_HERSHEY_SIMPLEX, 0.3, color, 1)
        
        # Convert to PIL Image and display
        pil_image = Image.fromarray(frame_rgb)
        pil_image = pil_image.resize((800, 600), Image.Resampling.LANCZOS)
        self.photo = ImageTk.PhotoImage(pil_image)
        
        self.canvas.delete("all")
        self.canvas.create_image(400, 300, image=self.photo)
        
        # Update info labels
        self.update_info_labels()
        self.update_points_display()
    
    def update_info_labels(self):
        self.frame_info.config(text=f"Frame: {self.current_frame}")
        
        if self.current_frame_points:
            self.point_info.config(text=f"Point: {self.current_point_index + 1}/{len(self.current_frame_points)}")
            current_point = self.current_frame_points[self.current_point_index]
            point_name = current_point[0]
            likelihood = current_point[3]
            
            # Check if point already has a result
            result_text = ""
            if point_name in self.results[self.current_frame]:
                result = self.results[self.current_frame][point_name]
                result_text = f" ({'✓' if result else '✗'})"
            
            self.current_point_label.config(text=f"{point_name} (conf: {likelihood:.3f}){result_text}")
        else:
            self.point_info.config(text="No high-confidence points")
            self.current_point_label.config(text="")
        
        # Update progress
        total_reviewed = sum(len(frame_results) for frame_results in self.results.values())
        self.progress_label.config(text=f"Total points reviewed: {total_reviewed}")
    
    def get_frame_points(self, frame_num):
        points_info = []
        if frame_num >= len(self.df):
            return points_info
        
        row = self.df.iloc[frame_num]
        
        # Get all body parts in the order they appear in the CSV columns
        bodyparts = [col[0] for col in self.df.columns if col[0] != 'bodyparts']
        # Remove duplicates while preserving order
        seen = set()
        bodyparts = [x for x in bodyparts if not (x in seen or seen.add(x))]
        
        for bodypart in bodyparts:
            try:
                x = row[(bodypart, 'x')]
                y = row[(bodypart, 'y')]
                likelihood = row[(bodypart, 'likelihood')]
                
                if pd.notna(x) and pd.notna(y) and pd.notna(likelihood):
                    points_info.append((bodypart, x, y, likelihood))
            except KeyError:
                continue
        
        return points_info
    
    def update_points_display(self):
        self.points_text.delete(1.0, tk.END)
        
        for i, (point_name, x, y, likelihood) in enumerate(self.current_frame_points):
            prefix = ">>> " if i == self.current_point_index else "    "
            
            # Add result indicator
            result_indicator = ""
            if point_name in self.results[self.current_frame]:
                result = self.results[self.current_frame][point_name]
                result_indicator = " ✓" if result else " ✗"
            
            line = f"{prefix}{point_name}: ({x:.1f}, {y:.1f}) - {likelihood:.3f}{result_indicator}\n"
            self.points_text.insert(tk.END, line)
        
        # Scroll to current point
        if self.current_frame_points:
            self.points_text.see(f"{self.current_point_index + 1}.0")
    
    def prev_point(self):
        if self.current_frame_points:
            self.current_point_index = (self.current_point_index - 1) % len(self.current_frame_points)
            self.show_frame()
    
    def next_point(self):
        if self.current_frame_points:
            self.current_point_index = (self.current_point_index + 1) % len(self.current_frame_points)
            self.show_frame()
    
    def prev_frame(self):
        step = 10 * 30  # Change by # seconds (assuming 30 FPS)
        if self.current_frame > 0:
            self.current_frame -= step
            self.load_frame_points()
            self.show_frame()
    
    def next_frame(self):
        step = 10 * 30  # Change by # seconds (assuming 30 FPS)
        self.current_frame += step
        self.load_frame_points()
        self.show_frame()
    
    def mark_point_accurate(self):
        if self.current_frame_points:
            point_name = self.current_frame_points[self.current_point_index][0]
            self.results[self.current_frame][point_name] = True
            # print(f"Frame {self.current_frame}, Point {point_name}: Marked as ACCURATE")
            self.next_point()
    
    def mark_point_inaccurate(self):
        if self.current_frame_points:
            point_name = self.current_frame_points[self.current_point_index][0]
            self.results[self.current_frame][point_name] = False
            # print(f"Frame {self.current_frame}, Point {point_name}: Marked as INACCURATE")
            self.next_point()
    
    def skip_point(self):
        print(f"Frame {self.current_frame}, Point {self.current_frame_points[self.current_point_index][0]}: SKIPPED")
        self.next_point()
    
    def on_key_press(self, event):
        if event.char.lower() == 'y' or event.keysym in ['plus']:
            self.mark_point_accurate()
        elif event.char.lower() == 'n' or event.keysym in ['minus']:
            self.mark_point_inaccurate()
        elif event.char.lower() in ['s', '0'] or event.keysym in ['insert']:
            self.skip_point()
        elif event.keysym == 'Left':
            self.prev_point()
        elif event.keysym == 'Right':
            self.next_point()
        elif event.keysym in ['Up', 'Prior']:
            self.prev_frame()
        elif event.keysym in ['Down', 'Next']:
            self.save_results() # save results when moving to next frame
            self.next_frame()
        elif event.char.lower() == 'ctrl+s':  # Save shortcut
            self.save_results()
    
    def run(self):
        self.root.mainloop()
        if self.cap:
            self.cap.release()
        return self.results

#%% Main execution block
if __name__ == "__main__":
    # Create and run the GUI
    # Select folder
    folder_path = r'\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\OpBox-S-2025-06-24\SampleResults'

    # Prompt user to select folder and CSV file
    root = tk.Tk()
    root.withdraw()  # Hide the main window

    # Find CSV files in the folder
    csv_files = glob.glob(os.path.join(folder_path, "*.csv"))
    csv_files = [f for f in csv_files if not f.endswith("_validation.csv")]  # Exclude validation files

    if not csv_files:
        messagebox.showerror("Error", "No CSV files found in the selected folder.")
        exit()

    # If multiple CSV files, let user choose
    if len(csv_files) == 1:
        filename_csv = os.path.basename(csv_files[0])
    else:
        csv_files.sort()
        # Create selection dialog
        selection_window = tk.Toplevel()
        selection_window.title("Select CSV File")
        selection_window.geometry("600x300")
        
        tk.Label(selection_window, text="Select a CSV file to process:", font=("Arial", 12)).pack(pady=10)
        
        selected_file = tk.StringVar()
        
        # Create listbox with scrollbar
        frame = tk.Frame(selection_window)
        frame.pack(pady=10, padx=20, fill=tk.BOTH, expand=True)
        
        listbox = tk.Listbox(frame, font=("Arial", 10))
        scrollbar = tk.Scrollbar(frame, orient="vertical", command=listbox.yview)
        listbox.configure(yscrollcommand=scrollbar.set)
        
        for csv_file in csv_files:
            listbox.insert(tk.END, os.path.basename(csv_file))
        
        listbox.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        scrollbar.pack(side=tk.RIGHT, fill=tk.Y)
        
        def on_select():
            selection = listbox.curselection()
            if selection:
                selected_file.set(os.path.basename(csv_files[selection[0]]))
                selection_window.destroy()
        
        tk.Button(selection_window, text="Select", command=on_select, font=("Arial", 12)).pack(pady=10)
        
        selection_window.wait_window()
        
        filename_csv = selected_file.get()
        if not filename_csv:
            print("No CSV file selected. Exiting.")
            exit()

    root.destroy()

    # folder_path = r"C:\Temp\Dlc"
    # filename_csv = 'K0289_20241210-180006_Box05DLC_resnet50_OpBoxJun24shuffle10_650000.csv'
    
    checker = FrameLabelChecker(folder_path, filename_csv)
    results = checker.run()

    # Print summary statistics
    print(f"\nValidation results:")
    total_points = 0
    accurate_points = 0
    inaccurate_points = 0

    for frame_num, frame_results in results.items():
        for point_name, is_accurate in frame_results.items():
            total_points += 1
            if is_accurate:
                accurate_points += 1
            else:
                inaccurate_points += 1

    print(f"Total points reviewed: {total_points}")
    print(f"Accurate: {accurate_points}")
    print(f"Inaccurate: {inaccurate_points}")
    if total_points > 0:
        print(f"Accuracy rate: {accurate_points/total_points*100:.1f}%")
