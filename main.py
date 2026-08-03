import os
import sys
import subprocess
from PySide6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, QHBoxLayout,
    QLabel, QPushButton, QSpinBox, QTextEdit, QFrame, QButtonGroup,
    QRadioButton
)
from PySide6.QtCore import Qt, QThread, Signal
from PySide6.QtGui import QFont

class MipsRunnerThread(QThread):
    """Background thread to execute MARS so the GUI doesn't freeze."""
    output_ready = Signal(str)

    def __init__(self, pattern_type, rows):
        super().__init__()
        self.pattern_type = pattern_type
        self.rows = rows

    def run(self):
        mars_path = "Mars4_5 (1).jar"  # Make sure this matches your MARS file name
        asm_path = "patterns.asm"  # Your MIPS file

        if not os.path.exists(mars_path) or not os.path.exists(asm_path):
            self.output_ready.emit(
                f"Error: Missing files!\nEnsure '{mars_path}' and '{asm_path}' "
                f"are in this directory:\n{os.getcwd()}"
            )
            return

        try:
            # Command to run MARS via CLI passing arguments to the MIPS program
            # We pass the arguments sequentially which MARS reads via standard input simulation
            cmd = ["java", "-jar", mars_path, "nc", asm_path]

            # Open the process
            process = subprocess.Popen(
                cmd,
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True
            )

            # Simulate typing inputs into MARS console: Type + Newline + Rows + Newline
            input_data = f"{self.pattern_type}\n{self.rows}\n"
            stdout, stderr = process.communicate(input=input_data)

            if stderr:
                self.output_ready.emit(f"MIPS Error:\n{stderr}")
            else:
                # Clean up MARS prompt echo text if necessary to extract pure pattern output
                self.output_ready.emit(stdout.strip())

        except Exception as e:
            self.output_ready.emit(f"Failed to execute MARS: {str(e)}")


class PatternGui(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("MIPS Pattern Generator Frontend")
        self.resize(600, 500)
        self.init_ui()

    def init_ui(self):
        # Main layout configuration
        main_widget = QWidget()
        self.setCentralWidget(main_widget)
        layout = QVBoxLayout(main_widget)

        # 1. Pattern Selector Controls
        layout.addWidget(QLabel("<b>Select Pattern Type:</b>"))
        self.btn_group = QButtonGroup(self)

        self.rad_pyramid = QRadioButton("Number Pyramid (1)")
        self.rad_pascal = QRadioButton("Pascal Triangle (2)")
        self.rad_star = QRadioButton("Star Pattern (3)")
        self.rad_pyramid.setChecked(True) # Default choice

        self.btn_group.addButton(self.rad_pyramid, 1)
        self.btn_group.addButton(self.rad_pascal, 2)
        self.btn_group.addButton(self.rad_star, 3)

        layout.addWidget(self.rad_pyramid)
        layout.addWidget(self.rad_pascal)
        layout.addWidget(self.rad_star)

        # 2. Row Input Configuration
        row_layout = QHBoxLayout()
        row_layout.addWidget(QLabel("<b>Number of Rows (1-15):</b>"))
        self.spin_rows = QSpinBox()
        self.spin_rows.setRange(1, 15)
        self.spin_rows.setValue(5)
        row_layout.addWidget(self.spin_rows)
        row_layout.addStretch()
        layout.addLayout(row_layout)

        # 3. Execution Trigger
        self.btn_generate = QPushButton("Generate Pattern via MIPS")
        self.btn_generate.setStyleSheet("background-color: #2b78e4; color: white; font-weight: bold; padding: 6px;")
        self.btn_generate.clicked.connect(self.run_mips)
        layout.addWidget(self.btn_generate)

        # 4. Monospaced Terminal Output Display
        layout.addWidget(QLabel("<b>Output Window:</b>"))
        self.txt_output = QTextEdit()
        self.txt_output.setReadOnly(True)
        self.txt_output.setFont(QFont("Courier New", 11))  # Crucial for pattern alignments
        layout.addWidget(self.txt_output)

    def run_mips(self):
        # Determine selection index
        pattern_type = self.btn_group.checkedId()
        rows = self.spin_rows.value()

        self.txt_output.setText("Running MIPS code in MARS framework...")
        self.btn_generate.setEnabled(False)

        # Spin off background execution task
        self.runner = MipsRunnerThread(pattern_type, rows)
        self.runner.output_ready.connect(self.display_output)
        self.runner.start()

    def display_output(self, text):
        self.txt_output.setText(text)
        self.btn_generate.setEnabled(True)


if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = PatternGui()
    window.show()
    sys.exit(app.exec())