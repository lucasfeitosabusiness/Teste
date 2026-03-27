import Foundation
import AVFoundation
import Speech

class SpeechRecognizer: ObservableObject {
    @Published var isRunning = false
    @Published var detectedSpeech = false

    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale.current)
    private var silenceTimer: Timer?
    private var sensitivity: Double = 0.5

    func start(sensitivity: Double) {
        self.sensitivity = sensitivity
        requestPermissions { [weak self] granted in
            guard granted else { return }
            DispatchQueue.main.async {
                self?.startRecognition()
            }
        }
    }

    func stop() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        audioEngine = nil
        recognitionRequest = nil
        recognitionTask = nil
        silenceTimer?.invalidate()
        DispatchQueue.main.async {
            self.isRunning = false
            self.detectedSpeech = false
        }
    }

    private func requestPermissions(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { authStatus in
            guard authStatus == .authorized else { completion(false); return }
            completion(true)
        }
    }

    private func startRecognition() {
        let engine = AVAudioEngine()
        audioEngine = engine

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        recognitionRequest = request

        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            self?.processAudioBuffer(buffer)
        }

        recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }
            if let result = result, !result.bestTranscription.formattedString.isEmpty {
                DispatchQueue.main.async {
                    self.detectedSpeech = true
                    self.scheduleSilenceReset()
                }
            }
            if error != nil {
                self.stop()
                // Auto-restart
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    self.start(sensitivity: self.sensitivity)
                }
            }
        }

        do {
            try engine.start()
            isRunning = true
        } catch {
            print("AudioEngine failed: \(error)")
        }
    }

    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)
        var sum: Float = 0
        for i in 0..<frameLength {
            sum += abs(channelData[i])
        }
        let average = sum / Float(frameLength)
        let threshold = Float(0.02 * (1.0 - sensitivity))

        DispatchQueue.main.async {
            let detected = average > threshold
            if detected != self.detectedSpeech {
                self.detectedSpeech = detected
            }
            if detected {
                self.scheduleSilenceReset()
            }
        }
    }

    private func scheduleSilenceReset() {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
                self?.detectedSpeech = false
            }
        }
    }
}
