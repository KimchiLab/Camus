import pynvml
import datetime
import time
import sys

def log_gpu_power(log_file="gpu_power_log.txt"):
    """
    Grabs the power usage for all available GPUs and logs it to a file.

    Args:
        log_file (str): The path to the text file for logging.
    """
    try:
        # Initialize NVML
        pynvml.nvmlInit()
        
        # Get the number of available GPUs
        device_count = pynvml.nvmlDeviceGetCount()

        for i in range(device_count):
            handle = pynvml.nvmlDeviceGetHandleByIndex(i)
            
            # Get the power usage in milliwatts
            power_mW = pynvml.nvmlDeviceGetPowerUsage(handle)
            
            # Convert to watts
            power_W = power_mW / 1000.0
            
            # Get the GPU name for identification in the log
            gpu_name = pynvml.nvmlDeviceGetName(handle)
            print(gpu_name)
            
            # Format the log entry
            timestamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            log_entry = f"[{timestamp}] GPU {i}: {gpu_name}, Power Usage: {power_W:.2f} W\n"
            
            #Print entry to screen
            print(log_entry)
            
            # Write the entry to the log file
            with open(log_file, 'a') as f:
                f.write(log_entry)
                
    except pynvml.NVMLError as error:
        print(f"NVML error: {error}. Ensure NVIDIA drivers are installed.")
    except Exception as e:
        print(f"An unexpected error occurred: {e}")
    finally:
        # Always shut down NVML to release resources
        pynvml.nvmlShutdown()

def main():
    """
    Main loop to repeatedly log GPU power usage.
    """
    print("Starting GPU power logging. Press Ctrl+C to stop.")
    try:
        while True:
            log_gpu_power()
            time.sleep(5) # Wait for 5 seconds
    except KeyboardInterrupt:
        print("\nStopping GPU power logging.")
        # Optional: Add a final log entry for the shutdown.
        with open("gpu_power_log.txt", 'a') as f:
            f.write(f"\n[{datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] --- Session ended ---\n")
    except Exception as e:
        print(f"An unexpected error occurred in the main loop: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()