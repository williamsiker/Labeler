import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material
import QtQuick.Dialogs
import com.company.labeler 1.0

ApplicationWindow {
    id: window
    visible: true
    width: 1000
    height: 700
    title: "Image Labeler"

    Material.theme: Material.Dark
    Material.accent: Material.Teal

    property var classColors: ["red", "blue", "green", "yellow", "purple", "orange"]
    property var boundingBoxes: []
    property int currentImageIndex: 0

    LabelerBackend {
        id: backend
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent

            ToolButton {
                text: "Open Project"
                onClicked: folderDialog.open()
            }

            ToolButton {
                text: "Open Image"
                onClicked: openImageDialog.open()
            }

            Label {
                text: "Labeler"
                font.bold: true
                Layout.alignment: Qt.AlignVCenter
            }

            ToolButton {
                text: "Add Class"
                onClicked: addClassDialog.open()
                Layout.alignment: Qt.AlignRight
            }
        }
    }

    FileDialog {
        id: openImageDialog
        title: "Select Image File"
        onAccepted: {
            console.log("Selected file: " + openImageDialog.currentFile)
            img.source = "file:///" + openImageDialog.currentFile
        }
    }

    FolderDialog {
        id: folderDialog
        title: "Select Project Folder"
        onAccepted: {
            var projectPath = folderDialog.selectedFolder.toString().replace("file:///", "")
            console.log("Selected project path: " + projectPath)
            var imagePaths = backend.searchImages(projectPath)
            backend.openProject(projectPath, imagePaths)
            imageModel.clear()
            var images = backend.getImageQueue()
            for (var i = 0; i < images.length; i++) {
                imageModel.append({ name: images[i] })
            }
            labelModel.clear()
            var classes = backend.getClasses()
            for (var i = 0; i < classes.length; i++) {
                labelModel.append({ name: classes[i] })
            }
            if (imageModel.count > 0) {
                currentImageIndex = 0
                updateImage()
            }
        }
    }

    Dialog {
        id: addClassDialog
        title: "Add New Class"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        
        contentItem: ColumnLayout {
            spacing: 10
            TextField {
                id: classNameField
                placeholderText: "Enter class name"
            }
        }

        onAccepted: {
            if (classNameField.text !== "") {
                backend.addClass(classNameField.text)
                classNameField.text = ""
                labelModel.clear()
                var classes = backend.getClasses()
                for (var i = 0; i < classes.length; i++) {
                    labelModel.append({ name: classes[i] })
                }
            }
        }
    }

    StackLayout {
        anchors.fill: parent
        currentIndex: 1

        // Left panel: radio buttons for labels
        ListView {
            id: labelList
            Layout.preferredWidth: window.width < 600 ? 0 : 200
            Layout.fillHeight: true
            visible: window.width >= 600

            model: ListModel {
                id: labelModel
            }

            delegate: RadioButton {
                text: model.name
                width: parent.width
                ButtonGroup.group: labelGroup

                Component.onCompleted: {
                    if (index === 0)
                        checked = true
                }
            }

            ButtonGroup {
                id: labelGroup
            }
        }

        // Right panel: image with bounding boxes
        Item {
            id: imagePanel
            Layout.fillWidth: true

            Rectangle {
                anchors.fill: parent
                color: "black"
            }

            Image {
                id: img
                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                onStatusChanged: {
                    if (status === Image.Error)
                        console.log("Error loading image: " + source)
                    else if (status === Image.Ready)
                        console.log("Image loaded successfully: " + source)
                }
            }

            Canvas {
                id: canvas
                anchors.fill: parent

                onPaint: {
                    var ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    for (var i = 0; i < boundingBoxes.length; i++) {
                        var box = boundingBoxes[i];
                        ctx.strokeStyle = box.color;
                        ctx.lineWidth = 2;
                        ctx.strokeRect(box.x, box.y, box.width, box.height);
                    }
                }
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                property var startPoint: Qt.point(0, 0)
                property bool drawing: false

                onPressed: (mouse) => {
                    startPoint = Qt.point(mouse.x, mouse.y)
                    drawing = true
                }

                onPositionChanged: (mouse) => {
                    if (drawing) {
                        canvas.requestPaint()
                    }
                }

                onReleased: (mouse) => {
                    if (drawing && labelGroup.checkedButton) {
                        drawing = false
                        var classIndex = labelGroup.checkedButton.index
                        var box = {
                            "x": startPoint.x,
                            "y": startPoint.y,
                            "width": mouse.x - startPoint.x,
                            "height": mouse.y - startPoint.y,
                            "color": classColors[classIndex % classColors.length]
                        }
                        boundingBoxes.push(box)
                        canvas.requestPaint()

                        var normalizedBox = {
                            "x": box.x / img.width,
                            "y": box.y / img.height,
                            "width": box.width / img.width,
                            "height": box.height / img.height
                        }
                        backend.saveBoundingBox(imageModel.get(currentImageIndex).name, classIndex, normalizedBox)
                    }
                }
            }
        }
    }

    footer: ToolBar {
        RowLayout {
            anchors.fill: parent

            Button {
                text: "Previous"
                onClicked: {
                    if (currentImageIndex > 0) {
                        currentImageIndex--
                        updateImage()
                    }
                }
            }

            Button {
                text: "Next"
                onClicked: {
                    if (currentImageIndex < imageModel.count - 1) {
                        currentImageIndex++
                        updateImage()
                    }
                }
            }
        }
    }

    ListModel {
        id: imageModel
    }

    Image {
        id: nextImage
        visible: false
    }

    Image {
        id: prevImage
        visible: false
    }

    function updateImage() {
        console.log("Updating image. Index: " + currentImageIndex)
        if (imageModel.count > 0) {
            var imageName = imageModel.get(currentImageIndex).name
            var dataPath = backend.getProjectDataPath()
            var path = "file:///" + dataPath + "/images/" + imageName
            console.log("Image name: " + imageName)
            console.log("Data path: " + dataPath)
            console.log("Loading image from path: " + path)
            img.source = path
            boundingBoxes = []
            canvas.requestPaint()

            // Preload next and previous images
            if (currentImageIndex < imageModel.count - 1) {
                nextImage.source = "file:///" + backend.getProjectDataPath() + "/images/" + imageModel.get(currentImageIndex + 1).name
            }
            if (currentImageIndex > 0) {
                prevImage.source = "file:///" + backend.getProjectDataPath() + "/images/" + imageModel.get(currentImageIndex - 1).name
            }
        }
    }
}
