
import psutil
import pynvml
import subprocess
import shlex
import os
import os.path as path

# Define resource usage thresholds
CPU_THRESHOLD = 50.0
MEMORY_THRESHOLD = 50.0
GPU_THRESHOLD = 10.0


def check_cpu_memory():
    cpu = psutil.cpu_percent()
    mem = psutil.virtual_memory().percent
    exit_flag = False
    if cpu > CPU_THRESHOLD:
        print(f"CPU usage is too high to run DLC: {cpu}%")
        exit_flag = True
    if mem > MEMORY_THRESHOLD:
        print(f"Memory usage is too high to run DLC: {mem}%")
        exit_flag = True
    return exit_flag


def get_available_gpus():
    pynvml.nvmlInit()
    gpu_count = pynvml.nvmlDeviceGetCount()
    available = []
    if gpu_count < 1:
        print("No GPU found. DeepLabCut requires a GPU to run.")
        return available   
    for i in range(gpu_count):
        handle = pynvml.nvmlDeviceGetHandleByIndex(i)
        usage = pynvml.nvmlDeviceGetUtilizationRates(handle)
        if usage.gpu <= GPU_THRESHOLD:
            available.append(i)
        else:
            print(f"GPU {i} usage is too high to run DLC: {usage.gpu}%")
    return available


def main():
    log_file_prefix = "log_DlcCamusAnalyzeFoldersServerOrderNewestGpu"

    exit_flag = check_cpu_memory()
    available_gpus = get_available_gpus()
    if not exit_flag:
        print("System resources are sufficient to run DeepLabCut.")
        if not available_gpus:
            print("No GPUs are available to run DeepLabCut.")
        else:
            print(
                f"Available GPUs: {available_gpus}"
            )
            for i in available_gpus:
                log_file_path = f"C:\\GitHub\\Camus\\{log_file_prefix}{i}.txt"
                if path.exists(log_file_path):
                    os.remove(log_file_path)

                cmd_str = (f"%windir%\\system32\\cmd.exe "
                f"\"/c C:\\ProgramData\\Anaconda3\\Scripts\\activate.bat DEEPLABCUT "
                f"&& python \\GitHub\\Camus\\Code\\DeepLabCut\\DlcCamusAnalyzeFolders.py "
                f"--project \\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology"
                f"\\Kimchi_Lab\\AnimalProjects\\DLC\\Camus-S-2023-12-22 "
                f"--folder \\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology"
                f"\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus "
                f"--subfolder 1 --gpu {i} --order N --videocreation N --num_shuffle -1 --csv Y --yaml config.yaml\""
                f" >> {log_file_path} 2>&1"
                )
                print(f"Starting DLC on GPU {i}")
                subprocess.Popen(
                    cmd_str,
                    shell=True, creationflags=subprocess.CREATE_NEW_CONSOLE
                )


if __name__ == "__main__":
    main()
