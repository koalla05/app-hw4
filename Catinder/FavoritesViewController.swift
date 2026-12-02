import UIKit

/// Favorites screen: saved cats listed vertically in insertion order (earliest at the top),
/// each with a remove button, or an empty-state message.
final class FavoritesViewController: UIViewController {
    private let viewModel: FavoritesViewModel
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let emptyLabel = UILabel()
    private var rows: [FavoritesViewModel.Row] = []

    init(viewModel: FavoritesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        title = "Favorites"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground

        tableView.dataSource = self
        tableView.register(FavoriteCell.self, forCellReuseIdentifier: FavoriteCell.reuseIdentifier)
        tableView.allowsSelection = false
        tableView.accessibilityIdentifier = "favorites.list"

        emptyLabel.text = "No favorites yet.\nTap Favorite on a cat to save it."
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.font = .preferredFont(forTextStyle: .body)
        emptyLabel.adjustsFontForContentSizeCategory = true
        emptyLabel.accessibilityIdentifier = "favorites.empty"

        [tableView, emptyLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            emptyLabel.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 32),
            emptyLabel.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -32)
        ])

        viewModel.onChange = { [weak self] in self?.reload() }
        reload()
    }

    private func reload() {
        rows = viewModel.rows
        tableView.reloadData()
        tableView.isHidden = viewModel.isEmpty
        emptyLabel.isHidden = !viewModel.isEmpty
    }
}

extension FavoritesViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: FavoriteCell.reuseIdentifier, for: indexPath) as! FavoriteCell
        let row = rows[indexPath.row]
        cell.configure(with: row) { [weak self] in
            self?.viewModel.remove(id: row.id)
        }
        return cell
    }
}

/// One favorite: image, name (`favorite.<id>`, value = ID), breed and a remove button
/// (`favorite.remove.<id>`). The cell itself is not an accessibility element, so XCUITest
/// can reach the name and the button inside it individually.
private final class FavoriteCell: UITableViewCell {
    static let reuseIdentifier = "FavoriteCell"

    private let catImageView = UIImageView()
    private let nameLabel = UILabel()
    private let breedLabel = UILabel()
    private let removeButton = UIButton(type: .system)
    private var onRemove: (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        isAccessibilityElement = false

        catImageView.contentMode = .scaleAspectFit
        catImageView.preferredSymbolConfiguration = .init(pointSize: 28)
        catImageView.isAccessibilityElement = false

        nameLabel.font = .preferredFont(forTextStyle: .headline)
        nameLabel.adjustsFontForContentSizeCategory = true
        breedLabel.font = .preferredFont(forTextStyle: .subheadline)
        breedLabel.adjustsFontForContentSizeCategory = true
        breedLabel.textColor = .secondaryLabel

        var configuration = UIButton.Configuration.borderless()
        configuration.image = UIImage(systemName: "trash")
        configuration.baseForegroundColor = .systemRed
        removeButton.configuration = configuration
        removeButton.addAction(UIAction { [weak self] _ in self?.onRemove?() }, for: .primaryActionTriggered)

        let textStack = UIStackView(arrangedSubviews: [nameLabel, breedLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        let rowStack = UIStackView(arrangedSubviews: [catImageView, textStack, removeButton])
        rowStack.axis = .horizontal
        rowStack.alignment = .center
        rowStack.spacing = 12
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rowStack)

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            catImageView.widthAnchor.constraint(equalToConstant: 40),
            catImageView.heightAnchor.constraint(equalToConstant: 40),
            removeButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            removeButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            rowStack.topAnchor.constraint(equalTo: margins.topAnchor),
            rowStack.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            rowStack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            rowStack.trailingAnchor.constraint(equalTo: margins.trailingAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func configure(with row: FavoritesViewModel.Row, onRemove: @escaping () -> Void) {
        self.onRemove = onRemove
        catImageView.image = UIImage(systemName: row.imageName)
        catImageView.tintColor = row.subtitle == "Siamese" ? .systemTeal : .systemOrange
        nameLabel.text = row.title
        nameLabel.accessibilityIdentifier = "favorite.\(row.id)"
        nameLabel.accessibilityValue = row.id
        breedLabel.text = row.subtitle
        removeButton.accessibilityIdentifier = "favorite.remove.\(row.id)"
        removeButton.accessibilityLabel = "Remove \(row.title)"
    }
}
