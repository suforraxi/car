import os
import mne
from mne_bids import (write_raw_bids, BIDSPath)
import json

# Define paths

# Input data raw
# assuming the structure is: root_dir/T0/*_T0.edf, root_dir/T1/*_T1.edf, etc.
root_dir = "/Volumes/CrucialX6/matteo/car_raw/raw" 
# Output BIDS directory
bids_root = "/Volumes/CrucialX6/matteo/car_bids"
os.makedirs(bids_root, exist_ok=True)

# Initialize a mapping for subject IDs
subject_mapping = {}

# Define channel types for non-EEG channels
channel_types = {
    "EMG1+": "emg",
    "EMG2+": "emg",
    "ECG1+": "ecg",
    "ECG2+": "ecg",
    "MKR+": "misc"
}

# Iterate over session folders (T0, T1, etc.)
for session_idx in range(5):
    session_folder = f"T{session_idx}"
    session_path = os.path.join(root_dir, session_folder)

    if not os.path.exists(session_path):
        continue  # Skip missing sessions

    # Map session to BIDS format
    ses_label = f"{session_idx:02d}"

    # Iterate over EDF files in the session folder
    edf_files = [f for f in os.listdir(session_path) if f.endswith(".edf") and not f.startswith(".")]
    for edf_file in edf_files:
        # Extract subject ID from the filename (assuming format: XXXX_TY.edf)
        subj_id = edf_file.split("_")[0]  # Extract subject ID (XXXX)

        # Map subject ID to BIDS subject if not already mapped
        if subj_id not in subject_mapping:
            bids_subj_id = f"sub-{len(subject_mapping) + 1:02d}"
            subject_mapping[subj_id] = bids_subj_id
        else:
            bids_subj_id = subject_mapping[subj_id]

        # Read the raw EDF file
        edf_path = os.path.join(session_path, edf_file)
        raw = mne.io.read_raw_edf(edf_path, preload=True)

        # Dynamically identify non-EEG channels and set them as 'misc'
        eeg_channels = [ch for ch in raw.info['ch_names'] if ch.startswith('EEG')]
        non_eeg_channels = [ch for ch in raw.info['ch_names'] if ch not in eeg_channels]
        channel_types = {ch: 'misc' for ch in non_eeg_channels}

        # Set channel types in the raw object
        raw.set_channel_types(channel_types)

        # Create a BIDS path
        bids_path = BIDSPath(
            subject=bids_subj_id.replace("sub-", ""),
            session=ses_label,
            task="rest",
            run="01",
            root=bids_root,
            datatype="eeg",
            extension=".edf"
        )

        # Write to BIDS
        write_raw_bids(
            raw, bids_path, overwrite=True,
            format="EDF", allow_preload=True, verbose=True
        )

# Save the subject mapping to a JSON file
mapping_file = os.path.join(bids_root, "subject_mapping.json")
with open(mapping_file, "w") as f:
    json.dump(subject_mapping, f, indent=4)

print("BIDS conversion complete. Subject mapping saved to subject_mapping.json.")