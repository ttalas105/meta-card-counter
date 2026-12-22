"""Apply the local practice UI and preview meter to a fresh Meta CameraAccess checkout."""
from pathlib import Path
import sys
import os
import base64
import plistlib

root = Path(sys.argv[1]) / 'samples/CameraAccess'
app = root / 'CameraAccess'
def replace(path, old, new):
    text = path.read_text()
    if text.count(old) != 1:
        raise ValueError(f"Unexpected sample layout in {path.name}. Check MetaRevision.")
    path.write_text(text.replace(old,new))
project = root/'CameraAccess.xcodeproj/project.pbxproj'
project.write_text(project.read_text().replace('com.meta.wearables.external.CameraAccess','com.ttalas105.MetaCardCounter'))
replace(app/'Info.plist','<string>Camera Access</string>','<string>Count Practice</string>')
entry = app/'CameraAccessApp.swift'
replace(entry,'    WindowGroup {','''    WindowGroup {
      TabView {
        PracticeView().tabItem { Label("Practice", systemImage: "rectangle.stack") }
        camera.tabItem { Label("Glasses", systemImage: "eyeglasses") }
      }
    }
  }

  private var camera: some View {
    ZStack {''')
vm = app/'ViewModels/CameraViewModel.swift'
replace(vm,'final class CameraViewModel {','''final class CameraViewModel {
  private(set) var previewStats = "Waiting for frames"
  @ObservationIgnored private var meterStart: Int64 = 0
  @ObservationIgnored private var frames = 0''')
replace(vm,'          self.presentationQueue?.enqueue(image,','''          let elapsed = arrivedAtMs - self.meterStart
          self.frames += 1
          if elapsed >= 1000 {
            if elapsed < 2500 {
              let fps = Double(self.frames) * 1000 / Double(elapsed)
              self.previewStats = String(format: "%.1f fps · %d × %d", fps,
                Int(image.size.width * image.scale), Int(image.size.height * image.scale))
            } else {
              self.previewStats = "Measuring…"
            }
            self.frames = 0
            self.meterStart = arrivedAtMs
          }
          self.presentationQueue?.enqueue(image,''')
replace(app/'Views/CameraView.swift','      previewBackground\n','''      previewBackground
        .overlay {
          if viewModel.isStreaming {
            Text(viewModel.previewStats).font(.caption.monospacedDigit())
              .padding(7).foregroundStyle(.white).background(.black.opacity(0.7), in: Capsule())
              .offset(y: -155).allowsHitTesting(false)
          }
        }
''')

# Test the accessory path independently of the experimental Wi-Fi Aware pairing flow.
for path in (app/'Info.plist', app/'CameraAccess.entitlements'):
    settings = plistlib.loads(path.read_bytes())
    if path.name == 'Info.plist':
        settings.pop('WiFiAwareServices', None)
        settings['UISupportedExternalAccessoryProtocols'] = ['com.meta.ar.wearable']
        settings['UIBackgroundModes'].append('external-accessory')
    else:
        settings.pop('com.apple.developer.wifi-aware', None)
    path.write_bytes(plistlib.dumps(settings, sort_keys=False))
replace(vm,'      newCamera.stream.start()', '''      newCamera.stream.start()
      Task { @MainActor [weak self, weak newCamera] in
        try? await Task.sleep(for: .seconds(25))
        guard let self, let newCamera, self.camera === newCamera,
              self.streamState == .starting || self.streamState == .waitingForDevice else { return }
        self.stopStreaming()
        self.showError("No camera stream after 25 seconds. Check the glasses are awake, Bluetooth is connected and no call or recording is active. Then retry Preview.")
      }''')
replace(app/'Views/CameraView.swift','        bottomBar\n','''        if viewModel.isStreaming && !viewModel.isRecording && viewModel.activePreview == nil {
          ScanButton(frame: viewModel.currentVideoFrame).padding(.bottom, 8)
        } else if viewModel.isRecording && viewModel.activePreview == nil {
          Text("Recording · Review after Stop")
            .font(.subheadline.bold()).foregroundStyle(.white)
            .padding(9).background(.black.opacity(0.75),in:Capsule()).padding(.bottom,8)
        }
        bottomBar
''')
replace(vm,'StreamingResolution.low','StreamingResolution.high')
replace(app/'Views/CameraView.swift','            Text(viewModel.previewStats)', '''            GeometryReader { geo in
              let width = max(geo.size.width, geo.size.height * 9 / 16)
              RoundedRectangle(cornerRadius: 7)
                .stroke(Color.mint, lineWidth: 2)
                .frame(width: width * 0.44, height: width * 0.62)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }.allowsHitTesting(false)
            Text(viewModel.previewStats)''')
replace(entry,'        camera.tabItem', '''        ReviewView(capture:nil).tabItem { Label("Review", systemImage:"photo") }
        camera.tabItem''')
preview=app/'Views/CapturePreviewView.swift'
replace(preview,'  @State private var showShareSheet = false','''  @State private var showShareSheet = false
  @State private var reviewing = false''')
replace(preview,'        CircleButton(icon: "square.and.arrow.up"', '''        if case .photo(let image) = preview {
          Button("Review photo") { reviewing = true }
            .buttonStyle(.borderedProminent).tint(.mint).foregroundStyle(.black)
            .sheet(isPresented:$reviewing) { ReviewView(capture:image) }
        }
        CircleButton(icon: "square.and.arrow.up"''')
replace(preview,'  var body: some View {\n    ZStack {','''  var body: some View {
    if case .video(let url) = preview {
      SessionReview(url:url,close:onDismiss)
    } else {
      photoPreview
    }
  }

  private var photoPreview: some View {
    ZStack {''')
replace(preview,'    if case .video(let url) = preview {\n      _player = State(initialValue: AVPlayer(url: url))\n    }','')
# Keep optional personal practice examples out of the source repository.
practice_path = os.getenv("PRACTICE_FEATURES")
features = Path(practice_path).read_bytes() if practice_path else b''
# The pinned sample explicitly lists source files. Build one generated entry point
# while keeping review, model and UI sources separate in this repository.
with entry.open('a') as out:
    for path in sorted(Path('Practice').glob('*.swift')):
        out.write(f'\n// MARK: - {path.stem}\n')
        out.write(path.read_text() + '\n')
    out.write('\nprivate let localPracticeFeatures = "' + base64.b64encode(features).decode() + '"\n')
