pragma Singleton
import QtQuick

// Gemeinsamer Zustand aller Hintergründe in einem Prozess. Der Sperrbildschirm
// öffnet pro Bildschirm ein Fenster, alle in derselben QML-Engine; den
// Passwort-Dialog zeigt er aber nur auf einem. So bremsen trotzdem alle ab.
QtObject {
    property int promptCount: 0
}
