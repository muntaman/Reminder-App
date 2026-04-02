import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ReminderCaptureViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 16) {
                        Picker("Save As", selection: $viewModel.selectedType) {
                            ForEach(EntryType.allCases) { type in
                                Text(type.title).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)

                        Button(action: viewModel.toggleRecording) {
                            VStack(spacing: 10) {
                                Image(systemName: viewModel.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                    .font(.system(size: 72))
                                Text(viewModel.isRecording ? "Tap to stop" : "Tap to speak")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(viewModel.isRecording ? .red : .blue)

                        VStack(alignment: .leading, spacing: 8) {
                            Label("Transcript", systemImage: "waveform")
                                .font(.headline)
                            Text(viewModel.transcriptDisplayText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        }
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        Label("Confirm Details", systemImage: "checkmark.circle")
                            .font(.headline)

                        TextField("Title", text: $viewModel.title)
                            .textFieldStyle(.roundedBorder)

                        DatePicker("Date", selection: $viewModel.scheduledDate, displayedComponents: .date)
                        DatePicker("Time", selection: $viewModel.scheduledDate, displayedComponents: .hourAndMinute)

                        Picker("Type", selection: $viewModel.selectedType) {
                            ForEach(EntryType.allCases) { type in
                                Text(type.title).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)

                        if let note = viewModel.parseNote, !note.isEmpty {
                            Text(note)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Button("Save") {
                            Task {
                                await viewModel.save()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .disabled(!viewModel.canSave)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(20)
            }
            .navigationTitle("Voice Capture")
            .alert("Status", isPresented: $viewModel.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
            .task {
                await viewModel.prepare()
            }
        }
    }
}

#Preview {
    ContentView()
}
