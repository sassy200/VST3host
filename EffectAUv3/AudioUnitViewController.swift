import CoreAudioKit
import AVFoundation
import UIKit

public class AudioUnitViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: EffectAudioUnit?

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try EffectAudioUnit(componentDescription: componentDescription, options: [])
        audioUnit = unit
        return unit
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        preferredContentSize = CGSize(width: 480, height: 240)
        view.backgroundColor = .systemBackground

        let label = UILabel()
        label.text = "VST3 Host\nPass-through"
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .title2)
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
}
