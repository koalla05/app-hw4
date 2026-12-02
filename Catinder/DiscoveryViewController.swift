import UIKit

/// Discovery screen: shows one cat at a time with Next / Favorite, a loading indicator,
/// and an error state with Retry.
///
/// Controls that are unavailable in the current state are **hidden** (and disabled), not just
/// disabled: XCUITest reports a disabled-but-visible button as hittable.
final class DiscoveryViewController: UIViewController {
    private let viewModel: DiscoveryViewModel

    private let imageView = UIImageView()
    private let nameLabel = UILabel()
    private let breedLabel = UILabel()
    private let loadingIndicator = UIActivityIndicatorView(style: .large)
    private let loadingLabel = UILabel()
    private let errorLabel = UILabel()
    private lazy var retryButton = makeButton(title: "Retry", systemImage: "arrow.clockwise", id: "cat.retry") { [weak self] in
        self?.viewModel.retry()
    }
    private lazy var favoriteButton = makeButton(title: "Favorite", systemImage: "heart", id: "cat.favorite") { [weak self] in
        self?.viewModel.favorite()
    }
    private lazy var nextButton = makeButton(title: "Next", systemImage: "arrow.right", id: "cat.next") { [weak self] in
        self?.viewModel.next()
    }

    init(viewModel: DiscoveryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        title = "Discover"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureSubviews()
        layoutSubviews()

        viewModel.onStateChange = { [weak self] _ in self?.render() }
        viewModel.onFavoritesChange = { [weak self] in self?.updateFavoriteButton() }
        render()
        viewModel.start()
    }

    // MARK: - Rendering

    private func render() {
        let state = viewModel.state
        let isLoading = state == .loading || state == .idle
        let cat = viewModel.displayedCat
        let isFailed = state == .failed

        loadingIndicator.isHidden = !isLoading
        loadingLabel.isHidden = !isLoading
        isLoading ? loadingIndicator.startAnimating() : loadingIndicator.stopAnimating()

        imageView.isHidden = cat == nil
        nameLabel.isHidden = cat == nil
        breedLabel.isHidden = cat == nil
        if let cat {
            imageView.image = UIImage(systemName: cat.imageName)
            imageView.tintColor = cat.breedID == "siamese" ? .systemTeal : .systemOrange
            nameLabel.text = cat.id.capitalized
            nameLabel.accessibilityValue = cat.id
            breedLabel.text = cat.breedName
        }

        errorLabel.isHidden = !isFailed
        setAvailable(retryButton, isFailed)
        setAvailable(favoriteButton, cat != nil)
        // Next stays available after a failure as well; only hidden while a request is pending.
        setAvailable(nextButton, !isLoading)
        updateFavoriteButton()
    }

    private func setAvailable(_ button: UIButton, _ available: Bool) {
        button.isHidden = !available
        button.isEnabled = available
    }

    private func updateFavoriteButton() {
        let saved = viewModel.isDisplayedCatFavorite
        favoriteButton.configuration?.title = saved ? "Saved" : "Favorite"
        favoriteButton.configuration?.image = UIImage(systemName: saved ? "heart.fill" : "heart")
    }

    // MARK: - Setup

    private func configureSubviews() {
        imageView.contentMode = .scaleAspectFit
        imageView.preferredSymbolConfiguration = .init(pointSize: 160, weight: .regular)
        imageView.isAccessibilityElement = true
        imageView.accessibilityLabel = "Cat photo"
        imageView.accessibilityIdentifier = "cat.image"

        nameLabel.font = .preferredFont(forTextStyle: .largeTitle)
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.textAlignment = .center
        nameLabel.accessibilityIdentifier = "cat.name"

        breedLabel.font = .preferredFont(forTextStyle: .title3)
        breedLabel.adjustsFontForContentSizeCategory = true
        breedLabel.textColor = .secondaryLabel
        breedLabel.textAlignment = .center

        loadingIndicator.hidesWhenStopped = false
        loadingIndicator.isAccessibilityElement = true
        loadingIndicator.accessibilityLabel = "Loading a cat"
        loadingIndicator.accessibilityIdentifier = "cat.loading"

        loadingLabel.text = "Finding a cat…"
        loadingLabel.font = .preferredFont(forTextStyle: .body)
        loadingLabel.textColor = .secondaryLabel
        loadingLabel.textAlignment = .center

        errorLabel.text = "Couldn't load a cat. Please try again."
        errorLabel.font = .preferredFont(forTextStyle: .body)
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center
        errorLabel.accessibilityIdentifier = "cat.error"
    }

    private func layoutSubviews() {
        let contentStack = UIStackView(arrangedSubviews: [
            imageView, nameLabel, breedLabel, loadingIndicator, loadingLabel, errorLabel, retryButton
        ])
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 12
        contentStack.setCustomSpacing(24, after: errorLabel)

        let actionStack = UIStackView(arrangedSubviews: [favoriteButton, nextButton])
        actionStack.axis = .horizontal
        actionStack.spacing = 16
        actionStack.distribution = .fillEqually

        [contentStack, actionStack].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            imageView.heightAnchor.constraint(equalToConstant: 200),
            imageView.widthAnchor.constraint(equalToConstant: 200),

            contentStack.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            contentStack.centerYAnchor.constraint(equalTo: guide.centerYAnchor, constant: -40),
            contentStack.leadingAnchor.constraint(greaterThanOrEqualTo: guide.leadingAnchor, constant: 24),
            contentStack.trailingAnchor.constraint(lessThanOrEqualTo: guide.trailingAnchor, constant: -24),

            actionStack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 24),
            actionStack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -24),
            actionStack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -24),
            actionStack.heightAnchor.constraint(greaterThanOrEqualToConstant: 50)
        ])
    }

    private func makeButton(title: String, systemImage: String, id: String, action: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.image = UIImage(systemName: systemImage)
        configuration.imagePadding = 8
        configuration.cornerStyle = .large
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityIdentifier = id
        return button
    }
}
