find_package(Qt6 6.6 REQUIRED COMPONENTS QuickTest Test)
find_package(PlasmaQuick 6.0 REQUIRED)
find_package(Python3 REQUIRED COMPONENTS Interpreter)

add_executable(recentapplicationsmodel_test
    recentapplicationsmodel_test.cpp
    ${CMAKE_SOURCE_DIR}/src/recentapplicationsmodel.cpp
)
target_include_directories(recentapplicationsmodel_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(recentapplicationsmodel_test PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Test)
add_test(NAME recentapplicationsmodel_test COMMAND recentapplicationsmodel_test)

add_executable(spectrumanalyzer_test
    spectrumanalyzer_test.cpp
    ${CMAKE_SOURCE_DIR}/src/spectrumanalyzer.cpp
)

target_include_directories(spectrumanalyzer_test PRIVATE ${CMAKE_SOURCE_DIR}/src)

add_test(NAME spectrumanalyzer_test COMMAND spectrumanalyzer_test)

add_executable(commandclassification_test
    commandclassification_test.cpp
    ${CMAKE_SOURCE_DIR}/src/commandclassification.cpp
)

target_include_directories(commandclassification_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(commandclassification_test PRIVATE Qt6::Core KF6::CoreAddons)

add_test(NAME commandclassification_test COMMAND commandclassification_test)

add_executable(controlcenternightlightadapter_test
    controlcenternightlightadapter_test.cpp
    ${CMAKE_SOURCE_DIR}/src/controlcenternightlightadapter.cpp
)

target_include_directories(controlcenternightlightadapter_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(controlcenternightlightadapter_test PRIVATE
    Qt6::Core
    Qt6::DBus
    Qt6::Qml
    Qt6::Test
    KF6::ConfigCore
)

add_test(
    NAME controlcenternightlightadapter_test
    COMMAND controlcenternightlightadapter_test
)

add_executable(controlcentervolumeosdadapter_test
    controlcentervolumeosdadapter_test.cpp
    ${CMAKE_SOURCE_DIR}/src/controlcentervolumeosdadapter.cpp
)

target_include_directories(controlcentervolumeosdadapter_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(controlcentervolumeosdadapter_test PRIVATE
    Qt6::Core
    Qt6::Qml
    Qt6::Test
    KF6::ConfigCore
)

add_test(
    NAME controlcentervolumeosdadapter_test
    COMMAND controlcentervolumeosdadapter_test
)

add_executable(applicationcategoryclassifier_test
    applicationcategoryclassifier_test.cpp
    ${CMAKE_SOURCE_DIR}/src/applicationcategoryclassifier.cpp
)

target_include_directories(applicationcategoryclassifier_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(applicationcategoryclassifier_test PRIVATE Qt6::Core)

add_test(NAME applicationcategoryclassifier_test COMMAND applicationcategoryclassifier_test)

add_executable(dropurlpolicy_test
    dropurlpolicy_test.cpp
    ${CMAKE_SOURCE_DIR}/src/dropurlpolicy.cpp
)

target_include_directories(dropurlpolicy_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(dropurlpolicy_test PRIVATE Qt6::Core)

add_test(NAME dropurlpolicy_test COMMAND dropurlpolicy_test)

add_executable(dockitemsjsontransaction_test
    dockitemsjsontransaction_test.cpp
    ${CMAKE_SOURCE_DIR}/src/dockitemsjsontransaction.cpp
    ${CMAKE_SOURCE_DIR}/src/punchimenulayoutdocument.cpp
)

target_include_directories(dockitemsjsontransaction_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(dockitemsjsontransaction_test PRIVATE Qt6::Core KF6::ConfigCore)

add_test(NAME dockitemsjsontransaction_test COMMAND dockitemsjsontransaction_test)

add_executable(desktopshortcutwriter_test
    desktopshortcutwriter_test.cpp
    ${CMAKE_SOURCE_DIR}/src/desktopshortcutwriter.cpp
)

target_include_directories(desktopshortcutwriter_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(desktopshortcutwriter_test PRIVATE Qt6::Core)

add_test(NAME desktopshortcutwriter_test COMMAND desktopshortcutwriter_test)

add_executable(taskgeometryownershipbridge_test
    taskgeometryownershipbridge_test.cpp
    ${CMAKE_SOURCE_DIR}/src/taskgeometryownershipbridge.cpp
)

target_include_directories(taskgeometryownershipbridge_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(taskgeometryownershipbridge_test PRIVATE Qt6::Core Qt6::Qml)

add_test(NAME taskgeometryownershipbridge_test COMMAND taskgeometryownershipbridge_test)

add_executable(panellengthmodebridge_test
    panellengthmodebridge_test.cpp
    ${CMAKE_SOURCE_DIR}/src/panellengthmodebridge.cpp
)

target_include_directories(panellengthmodebridge_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(panellengthmodebridge_test PRIVATE Qt6::Core Qt6::Qml)

add_test(NAME panellengthmodebridge_test COMMAND panellengthmodebridge_test)

add_executable(panelrevealadapter_test
    panelrevealadapter_test.cpp
    ${CMAKE_SOURCE_DIR}/src/panelrevealadapter.cpp
)
target_include_directories(panelrevealadapter_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(panelrevealadapter_test PRIVATE
    Qt6::Quick
    Qt6::Test
    Plasma::Plasma
)
add_test(NAME panelrevealadapter_test COMMAND panelrevealadapter_test)
set_tests_properties(panelrevealadapter_test PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 15
)

add_executable(panelinputregionsynchronizer_test
    panelinputregionsynchronizer_test.cpp
    ${CMAKE_SOURCE_DIR}/src/panelinputregionsynchronizer.cpp
)
target_include_directories(panelinputregionsynchronizer_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(panelinputregionsynchronizer_test PRIVATE Qt6::Quick Qt6::Test)
add_test(NAME panelinputregionsynchronizer_test COMMAND panelinputregionsynchronizer_test)
set_tests_properties(panelinputregionsynchronizer_test PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 15)

add_executable(panelthemesurface_test
    panelthemesurface_test.cpp
    ${CMAKE_SOURCE_DIR}/src/panelthemesurface.cpp
)
target_include_directories(panelthemesurface_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(panelthemesurface_test PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_test(NAME panelthemesurface_test COMMAND panelthemesurface_test)
set_tests_properties(panelthemesurface_test PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 15)

add_executable(punchimenulayoutmodel_test
    punchimenulayoutmodel_test.cpp
    ${CMAKE_SOURCE_DIR}/src/applicationcategoryclassifier.cpp
    ${CMAKE_SOURCE_DIR}/src/punchimenulayoutdocument.cpp
    ${CMAKE_SOURCE_DIR}/src/punchimenulayoutmodel.cpp
)

target_include_directories(punchimenulayoutmodel_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(punchimenulayoutmodel_test PRIVATE Qt6::Core Qt6::Qml)

add_test(NAME punchimenulayoutmodel_test COMMAND punchimenulayoutmodel_test)

add_executable(punchimenulayoutcontroller_test
    punchimenulayoutcontroller_test.cpp
    ${CMAKE_SOURCE_DIR}/src/punchimenulayoutcontroller.cpp
    ${CMAKE_SOURCE_DIR}/src/punchimenulayoutdocument.cpp
)

target_include_directories(punchimenulayoutcontroller_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(punchimenulayoutcontroller_test PRIVATE Qt6::Core Qt6::Qml)

add_test(NAME punchimenulayoutcontroller_test COMMAND punchimenulayoutcontroller_test)

add_executable(blurbehindcontroller_test
    blurbehindcontroller_test.cpp
    ${CMAKE_SOURCE_DIR}/src/blurbehindcontroller.cpp
)

target_include_directories(blurbehindcontroller_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(blurbehindcontroller_test PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick KF6::WindowSystem)

add_test(NAME blurbehindcontroller_test COMMAND blurbehindcontroller_test)

add_executable(mediaartworkresolver_test
    mediaartworkresolver_test.cpp
    ${CMAKE_SOURCE_DIR}/src/mediaartworkresolver.cpp
)

target_include_directories(mediaartworkresolver_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(mediaartworkresolver_test PRIVATE Qt6::Core)

add_test(NAME mediaartworkresolver_test COMMAND mediaartworkresolver_test)

add_executable(mprisplayerselection_test
    mprisplayerselection_test.cpp
    ${CMAKE_SOURCE_DIR}/src/mprisplayerselection.cpp
)

target_include_directories(mprisplayerselection_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(mprisplayerselection_test PRIVATE Qt6::Core)

add_test(NAME mprisplayerselection_test COMMAND mprisplayerselection_test)

add_executable(dockthemevalidator_test
    dockthemevalidator_test.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemevalidator.cpp
)

target_include_directories(dockthemevalidator_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(dockthemevalidator_test PRIVATE Qt6::Core Qt6::Gui)

add_test(NAME dockthemevalidator_test COMMAND dockthemevalidator_test)

add_executable(dockthemerepository_test
    dockthemerepository_test.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemeremoval.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemerepository.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemevalidator.cpp
)

target_include_directories(dockthemerepository_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(dockthemerepository_test PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Test KF6::I18n KF6::KIOCore)

add_test(NAME dockthemerepository_test COMMAND dockthemerepository_test)

add_test(
    NAME translation_catalog_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/translation_catalog_test.sh
)

find_program(PYTHON3_EXECUTABLE python3 REQUIRED)
add_test(
    NAME plasma_config_auditor_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/plasma_config_auditor_test.py
)
add_test(
    NAME plasma_config_audit
    COMMAND ${PYTHON3_EXECUTABLE}
        ${CMAKE_SOURCE_DIR}/scripts-dev/audit-plasma-config.py
        --project-root ${CMAKE_SOURCE_DIR}
)
add_test(
    NAME project_version_test
    COMMAND ${PYTHON3_EXECUTABLE}
        ${CMAKE_SOURCE_DIR}/scripts-dev/check-version.py
)
add_test(
    NAME punchimenu_context_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/punchimenu_context_contract_test.py
)

add_test(
    NAME control_center_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/control_center_contract_test.py
)

add_test(
    NAME dock_middle_click_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/dock_middle_click_contract_test.py
)

add_test(
    NAME items_page_layout_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/items_page_layout_contract_test.py
)
add_test(
    NAME item_type_catalog_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/item_type_catalog_contract_test.py
)
add_test(
    NAME item_draft_form_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/item_draft_form_contract_test.py
)
add_test(
    NAME item_addition_page_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/item_addition_page_contract_test.py
)

add_test(
    NAME punchimenu_application_state_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/punchimenu_application_state_contract_test.py
)

add_test(
    NAME separator_editor_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/separator_editor_contract_test.py
)

add_test(
    NAME punchimenu_layout_persistence_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/punchimenu_layout_persistence_contract_test.py
)

add_test(
    NAME punchimenu_folder_ui_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/punchimenu_folder_ui_contract_test.py
)

add_test(
    NAME punchimenu_external_drag_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/punchimenu_external_drag_contract_test.py
)

add_test(
    NAME dock_container_launcher_drop_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/dock_container_launcher_drop_contract_test.py
)

add_test(
    NAME container_editor_launcher_drop_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/container_editor_launcher_drop_contract_test.py
)

add_test(
    NAME dock_wave_panel_geometry_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/dock_wave_panel_geometry_contract_test.py
)

add_test(
    NAME dock_overflow_geometry_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/dock_overflow_geometry_contract_test.py
)

add_test(
    NAME dock_dynamic_applications_reorder_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/dock_dynamic_applications_reorder_contract_test.py
)

add_test(
    NAME first_install_category_seed_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/first_install_category_seed_contract_test.py
)

add_test(
    NAME dynamic_applications_marker_space_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/dynamic_applications_marker_space_contract_test.py
)

add_test(
    NAME window_thumbnail_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/window_thumbnail_contract_test.py
)

add_test(
    NAME popup_menu_surface_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/popup_menu_surface_contract_test.py
)

add_test(
    NAME popup_background_blur_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/popup_background_blur_contract_test.py
)

add_test(
    NAME rounded_image_shader_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/rounded_image_shader_contract_test.py
)

add_test(
    NAME audio_spectrum_panel_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/audio_spectrum_panel_contract_test.py
)

add_test(
    NAME kubuntu_version_detection_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/kubuntu_version_detection_test.py
)

add_test(
    NAME options_panels_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/options_panels_contract_test.py
)

add_test(
    NAME media_trash_panels_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/media_trash_panels_contract_test.py
)

add_test(
    NAME timed_options_panel_contract_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/timed_options_panel_contract_test.py
)

add_test(
    NAME qmllint_debt_inventory_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/qmllint_debt_inventory_test.py
)

add_test(
    NAME qmllint_i18n_candidates_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/qmllint_i18n_candidates_test.py
)

add_test(
    NAME qmllint_debt_cycle_test
    COMMAND ${PYTHON3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/qmllint_debt_cycle_test.py
)

add_test(
    NAME debian_dependency_detection_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/debian_dependency_detection_test.sh
)

add_test(
    NAME neon_dependency_detection_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/neon_dependency_detection_test.sh
)

add_test(
    NAME arch_dependency_detection_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/arch_dependency_detection_test.sh
)

add_test(
    NAME qmllint_baseline_path_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/qmllint_baseline_path_test.sh
)

add_test(
    NAME developer_test_preflight_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/developer_test_preflight_test.py
)
set_tests_properties(developer_test_preflight_test PROPERTIES TIMEOUT 30)

add_test(
    NAME setup_logging_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/setup_logging_test.sh
)

add_test(
    NAME local_package_install_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/local_package_install_test.sh
)

add_test(
    NAME plasma_runtime_diagnostics_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/plasma_runtime_diagnostics_test.sh
)

add_test(
    NAME universal_package_selection_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/universal_package_selection_test.sh
)

add_test(
    NAME user_setup_contract_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/user_setup_contract_test.sh
)

add_test(
    NAME qtpaths_resolver_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/qtpaths_resolver_test.sh
)

add_test(
    NAME build_concurrency_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/build_concurrency_test.sh
)

add_test(
    NAME plasma_shell_control_test
    COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/plasma_shell_control_test.sh
)

add_executable(pipewirebackend_probe EXCLUDE_FROM_ALL
    pipewirebackend_probe.cpp
    ${CMAKE_SOURCE_DIR}/src/pipewireaudiobackend.cpp
    ${CMAKE_SOURCE_DIR}/src/spectrumanalyzer.cpp
)

target_include_directories(pipewirebackend_probe PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(pipewirebackend_probe PRIVATE PkgConfig::PipeWire)

add_executable(systemdiscovery_test
    ${CMAKE_SOURCE_DIR}/src/applicationcategoryclassifier.cpp
    ${CMAKE_SOURCE_DIR}/src/systemdiscovery.cpp
    ${CMAKE_SOURCE_DIR}/src/commandclassification.cpp
    ${CMAKE_SOURCE_DIR}/src/desktoplauncherresolver.cpp
    ${CMAKE_SOURCE_DIR}/src/desktopshortcutwriter.cpp
    ${CMAKE_SOURCE_DIR}/src/dropurlpolicy.cpp
    systemdiscovery_test.cpp
)
target_include_directories(systemdiscovery_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(systemdiscovery_test PRIVATE Qt6::Core Qt6::Qml KF6::ConfigCore KF6::Service KF6::KIOCore KF6::KIOGui KF6::KIOFileWidgets KF6::JobWidgets KF6::I18n Plasma::ActivitiesStats)
add_test(NAME systemdiscovery_test COMMAND systemdiscovery_test)

add_executable(trashintegration_test
    ${CMAKE_SOURCE_DIR}/src/trashintegration.cpp
    ${CMAKE_SOURCE_DIR}/src/dropurlpolicy.cpp
    trashintegration_test.cpp
)
target_include_directories(trashintegration_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(trashintegration_test PRIVATE
    Qt6::Core
    Qt6::Qml
    KF6::JobWidgets
    KF6::KIOCore
    KF6::KIOGui
)
add_test(NAME trashintegration_test COMMAND trashintegration_test)
set_tests_properties(trashintegration_test PROPERTIES SKIP_RETURN_CODE 77)

find_program(PUNCHI_DBUS_RUN_SESSION NAMES dbus-run-session REQUIRED)

add_executable(decorationbuttonprovider_test
    decorationbuttonprovider_test.cpp
    ${CMAKE_SOURCE_DIR}/src/decorationbuttonprovider.cpp
)
target_include_directories(decorationbuttonprovider_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(decorationbuttonprovider_test PRIVATE Qt6::Core Qt6::Qml Qt6::Test KF6::ConfigCore)
add_test(NAME decorationbuttonprovider_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:decorationbuttonprovider_test>)
set_tests_properties(decorationbuttonprovider_test PROPERTIES TIMEOUT 30)

add_executable(recentapplicationsadapter_test
    recentapplicationsadapter_test.cpp
    ${CMAKE_SOURCE_DIR}/src/recentapplicationsadapter.cpp
    ${CMAKE_SOURCE_DIR}/src/recentapplicationsmodel.cpp
)
target_include_directories(recentapplicationsadapter_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(recentapplicationsadapter_test PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Test
    KF6::ConfigCore KF6::KIOCore KF6::KIOGui KF6::Service Plasma::Activities Plasma::ActivitiesStats)
add_test(NAME recentapplicationsadapter_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:recentapplicationsadapter_test>)
set_tests_properties(recentapplicationsadapter_test PROPERTIES TIMEOUT 30)

add_executable(recentapplications_tracking_test
    recentapplications_tracking_test.cpp
    ${CMAKE_SOURCE_DIR}/src/recentapplicationsadapter.cpp
)
target_include_directories(recentapplications_tracking_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(recentapplications_tracking_test PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Test
    KF6::ConfigCore KF6::KIOCore KF6::KIOGui KF6::Service Plasma::Activities Plasma::ActivitiesStats)
add_test(NAME recentapplications_tracking_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:recentapplications_tracking_test>)
set_tests_properties(recentapplications_tracking_test PROPERTIES TIMEOUT 30)

add_executable(dockthemetrash_test
    dockthemetrash_test.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemerepository.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemeremoval.cpp
    ${CMAKE_SOURCE_DIR}/src/dockthemevalidator.cpp
)
target_include_directories(dockthemetrash_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(dockthemetrash_test PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Test KF6::I18n KF6::KIOCore)
add_test(NAME dockthemetrash_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_theme_trash_test.py
        ${PUNCHI_DBUS_RUN_SESSION} -- $<TARGET_FILE:dockthemetrash_test>)
set_tests_properties(dockthemetrash_test PROPERTIES TIMEOUT 30)


add_executable(plasmoid_full_load_test plasmoid_full_load_test.cpp)
add_executable(memory_cycle_test memory_cycle_test.cpp)
add_dependencies(memory_cycle_test
    punchidockintegration
    punchidockintegrationplugin
)
target_compile_definitions(memory_cycle_test PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
    PUNCHI_INTEGRATION_LIBRARY="$<TARGET_FILE:punchidockintegration>"
    PUNCHI_INTEGRATION_PLUGIN="$<TARGET_FILE:punchidockintegrationplugin>"
    PUNCHI_INTEGRATION_QMLDIR="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/qmldir"
    PUNCHI_INTEGRATION_QMLTYPES="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/punchidockintegration.qmltypes"
)
target_link_libraries(memory_cycle_test PRIVATE
    Qt6::Gui
    Qt6::Quick
    Qt6::Test
    KF6::ConfigQml
    KF6::CoreAddons
    KF6::Package
    Plasma::Plasma
    Plasma::PlasmaQuick
)
add_test(
    NAME memory_cycle_test
    COMMAND ${Python3_EXECUTABLE}
        ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION}
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        --
        $<TARGET_FILE:memory_cycle_test>
)
# Twenty-five open and close cycles of two full-screen overlays need more time
# than a single load check.
set_tests_properties(memory_cycle_test PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
    TIMEOUT 240
)

set(PUNCHI_QML_TEST_PLATFORM "offscreen" CACHE STRING
    "Qt platform plugin used by Punchi Dock QML runtime tests"
)
set(PUNCHI_QML_TEST_ENVIRONMENT
    "LANGUAGE=en;QT_QPA_PLATFORM=${PUNCHI_QML_TEST_PLATFORM};QT_QUICK_CONTROLS_STYLE=org.kde.desktop;XDG_CURRENT_DESKTOP=KDE"
)

add_executable(recent_applications_full_load_test recent_applications_full_load_test.cpp)
add_dependencies(recent_applications_full_load_test punchidockintegrationplugin)
target_include_directories(recent_applications_full_load_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_compile_definitions(recent_applications_full_load_test PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
    PUNCHI_INTEGRATION_LIBRARY="$<TARGET_FILE:punchidockintegration>"
    PUNCHI_INTEGRATION_PLUGIN="$<TARGET_FILE:punchidockintegrationplugin>"
    PUNCHI_INTEGRATION_QMLDIR="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/qmldir"
    PUNCHI_INTEGRATION_QMLTYPES="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/punchidockintegration.qmltypes"
)
target_link_libraries(recent_applications_full_load_test PRIVATE Qt6::Gui Qt6::Quick Qt6::Test
    KF6::ConfigQml KF6::CoreAddons KF6::Package Plasma::Plasma Plasma::PlasmaQuick)
add_test(NAME recent_applications_full_load_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:recent_applications_full_load_test>)
set_tests_properties(recent_applications_full_load_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT}"
    TIMEOUT 30)

add_executable(recent_applications_placement_full_load_test recent_applications_placement_full_load_test.cpp)
add_dependencies(recent_applications_placement_full_load_test punchidockintegrationplugin)
target_compile_definitions(recent_applications_placement_full_load_test PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
    PUNCHI_INTEGRATION_LIBRARY="$<TARGET_FILE:punchidockintegration>"
    PUNCHI_INTEGRATION_PLUGIN="$<TARGET_FILE:punchidockintegrationplugin>"
    PUNCHI_INTEGRATION_QMLDIR="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/qmldir"
    PUNCHI_INTEGRATION_QMLTYPES="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/punchidockintegration.qmltypes"
)
target_link_libraries(recent_applications_placement_full_load_test PRIVATE Qt6::Gui Qt6::Quick Qt6::Test
    KF6::ConfigQml KF6::CoreAddons KF6::Package Plasma::Plasma Plasma::PlasmaQuick)
# Keep all eight scenarios and assertions, with one isolated process and
# bounded deadline per case instead of one cumulative deadline for the matrix.
function(punchi_add_recent_placement_case test_name scenario)
    add_test(NAME ${test_name}
        COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
            ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
            -- $<TARGET_FILE:recent_applications_placement_full_load_test>
                placementAndContainerDragAcrossOrientations:${scenario})
    set_tests_properties(${test_name} PROPERTIES
        ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT}"
        TIMEOUT 30)
endfunction()
punchi_add_recent_placement_case(recent_applications_placement_full_load_test horizontal-panel)
foreach(scenario vertical-panel horizontal-floating vertical-floating
        horizontal-panel-media vertical-panel-media horizontal-floating-media vertical-floating-media)
    string(REPLACE "-" "_" suffix "${scenario}")
    punchi_add_recent_placement_case(recent_applications_placement_full_load_${suffix}_test "${scenario}")
endforeach()
add_dependencies(plasmoid_full_load_test
    punchidockintegration
    punchidockintegrationplugin
)
target_compile_definitions(plasmoid_full_load_test PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
    PUNCHI_INTEGRATION_LIBRARY="$<TARGET_FILE:punchidockintegration>"
    PUNCHI_INTEGRATION_PLUGIN="$<TARGET_FILE:punchidockintegrationplugin>"
    PUNCHI_INTEGRATION_QMLDIR="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/qmldir"
    PUNCHI_INTEGRATION_QMLTYPES="${CMAKE_BINARY_DIR}/bin/org/punchi/dock/punchidockintegration.qmltypes"
)
target_link_libraries(plasmoid_full_load_test PRIVATE
    Qt6::Gui
    Qt6::Quick
    Qt6::Test
    KF6::ConfigQml
    KF6::CoreAddons
    KF6::Package
    Plasma::Plasma
    Plasma::PlasmaQuick
)
add_test(
    NAME plasmoid_full_load_test
    COMMAND ${Python3_EXECUTABLE}
        ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION}
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        --
        $<TARGET_FILE:plasmoid_full_load_test>
)
set_tests_properties(plasmoid_full_load_test PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
    TIMEOUT 30
)

add_test(
    NAME test_environment_cleanup_test
    COMMAND ${Python3_EXECUTABLE}
        ${CMAKE_CURRENT_SOURCE_DIR}/test_environment_cleanup_test.py
)
set_tests_properties(test_environment_cleanup_test PROPERTIES TIMEOUT 15)

add_executable(punchi_qmltestrunner punchi_qmltestrunner.cpp)
target_link_libraries(punchi_qmltestrunner PRIVATE
    Qt6::Qml
    Qt6::QuickTest
    KF6::I18n
)
if(TARGET KF6::I18nQml)
    target_link_libraries(punchi_qmltestrunner PRIVATE KF6::I18nQml)
    target_compile_definitions(punchi_qmltestrunner PRIVATE
        PUNCHI_HAS_KLOCALIZED_QML_CONTEXT
    )
endif()

function(punchi_add_qml_test test_name qml_file)
    add_test(
        NAME ${test_name}
        COMMAND $<TARGET_FILE:punchi_qmltestrunner>
            -import ${CMAKE_BINARY_DIR}/bin
            -input ${CMAKE_CURRENT_SOURCE_DIR}/${qml_file}
    )
    # Extra arguments are appended to the shared environment. Use them only for
    # a test that must adapt its runtime to a service it loads.
    # QML component tests must load the module produced by this build: the
    # import path resolves org.punchi.dock and the library path keeps the
    # plugin from picking up an older installed libpunchidockintegration that
    # reports properties existing only in the work tree as missing.
    set(test_environment "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}")
    list(APPEND test_environment ${ARGN})
    set_tests_properties(${test_name} PROPERTIES
        ENVIRONMENT "${test_environment}"
        FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
        TIMEOUT 30
    )
endfunction()

add_test(NAME recent_applications_placement_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_container_discovery_test.py
        $<TARGET_FILE:config_items_qml_test_runner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/recent_applications_placement_test.qml)
set_tests_properties(recent_applications_placement_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)

add_test(NAME decoration_close_button_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_decoration_qml_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/decoration_close_button_test.qml)
set_tests_properties(decoration_close_button_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)

foreach(animation_profile IN ITEMS 4 0)
    if(animation_profile EQUAL 4)
        set(folder_motion_test_name folder_navigation_close_motion_test)
        set(folder_motion_test_functions "")
    else()
        set(folder_motion_test_name folder_navigation_close_instant_test)
        set(folder_motion_test_functions FolderNavigationCloseMotion::test_theme_motion_contract)
    endif()
    add_test(NAME ${folder_motion_test_name}
        COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
            ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
            -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_navigation_test.py
            ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_folder_motion_profile.py ${animation_profile}
            $<TARGET_FILE:punchi_qmltestrunner>
            -import ${CMAKE_BINARY_DIR}/bin
            -input ${CMAKE_CURRENT_SOURCE_DIR}/folder_navigation_close_motion_test.qml
            ${folder_motion_test_functions})
    set_tests_properties(${folder_motion_test_name} PROPERTIES
        ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PYTHONDONTWRITEBYTECODE=1;LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
        FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
        TIMEOUT 30)
endforeach()

foreach(animation_profile IN ITEMS 4 0)
    if(animation_profile EQUAL 4)
        set(folder_scroll_test_name folder_popup_scroll_origin_test)
    else()
        set(folder_scroll_test_name folder_popup_scroll_origin_instant_test)
    endif()
    add_test(NAME ${folder_scroll_test_name}
        COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
            ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
            -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_navigation_test.py
            ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_folder_motion_profile.py ${animation_profile}
            $<TARGET_FILE:punchi_qmltestrunner>
            -import ${CMAKE_BINARY_DIR}/bin
            -input ${CMAKE_CURRENT_SOURCE_DIR}/folder_popup_scroll_origin_test.qml)
    set_tests_properties(${folder_scroll_test_name} PROPERTIES
        ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PUNCHI_TEST_NATIVE_POPUP=1;PYTHONDONTWRITEBYTECODE=1;LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
        FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
        TIMEOUT 45)
endforeach()

add_executable(recent_general_qml_test_runner recent_general_qml_test_runner.cpp)
add_dependencies(recent_general_qml_test_runner punchidockintegrationplugin)
target_compile_definitions(recent_general_qml_test_runner PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
)
target_link_libraries(recent_general_qml_test_runner PRIVATE
    Qt6::Quick Qt6::QuickTest KF6::I18n KF6::Package Plasma::Plasma Plasma::PlasmaQuick
)
if(TARGET KF6::I18nQml)
    target_link_libraries(recent_general_qml_test_runner PRIVATE KF6::I18nQml)
    target_compile_definitions(recent_general_qml_test_runner PRIVATE PUNCHI_HAS_KLOCALIZED_QML_CONTEXT)
endif()
foreach(recent_config_test IN ITEMS recent_applications_ui_test recent_container_context_test recent_applications_count_ui_test recent_applications_kde_tracking_ui_test)
    add_test(NAME ${recent_config_test}
        COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
            $<TARGET_FILE:recent_general_qml_test_runner>
            -input ${CMAKE_CURRENT_SOURCE_DIR}/${recent_config_test}.qml
    )
    set_tests_properties(${recent_config_test} PROPERTIES
        ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT}"
        FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
        TIMEOUT 30
    )
endforeach()
add_test(NAME recent_application_tooltip_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/recent_application_tooltip_test.qml)
set_tests_properties(recent_application_tooltip_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)

punchi_add_qml_test(
    popup_coordinator_state_test
    popup_coordinator_state_test.qml
)
punchi_add_qml_test(
    task_popup_anchor_proxy_test
    task_popup_anchor_proxy_test.qml
)
punchi_add_qml_test(
    items_add_button_test
    items_add_button_test.qml
)
punchi_add_qml_test(
    item_type_selector_test
    item_type_selector_test.qml
)
punchi_add_qml_test(
    item_draft_controller_test
    item_draft_controller_test.qml
)
punchi_add_qml_test(
    item_configuration_dialog_test
    item_configuration_dialog_test.qml
)
punchi_add_qml_test(
    item_action_editor_layout_test
    item_action_editor_layout_test.qml
)
punchi_add_qml_test(
    punchi_menu_options_panel_test
    punchi_menu_options_panel_test.qml
)
punchi_add_qml_test(
    control_center_options_panel_test
    control_center_options_panel_test.qml
)
punchi_add_qml_test(
    item_configuration_options_panels_test
    item_configuration_options_panels_test.qml
)
punchi_add_qml_test(
    media_player_options_panel_test
    media_player_options_panel_test.qml
)
punchi_add_qml_test(
    trash_options_panel_test
    trash_options_panel_test.qml
)
punchi_add_qml_test(
    item_configuration_media_trash_panels_test
    item_configuration_media_trash_panels_test.qml
)
punchi_add_qml_test(
    timed_options_panel_test
    timed_options_panel_test.qml
)
punchi_add_qml_test(
    item_configuration_calendar_panel_test
    item_configuration_calendar_panel_test.qml
)
punchi_add_qml_test(
    items_page_note_test
    items_page_note_test.qml
)
punchi_add_qml_test(
    items_page_horizontal_layout_test
    items_page_horizontal_layout_test.qml
)
punchi_add_qml_test(
    control_center_shortcut_tile_test
    control_center_shortcut_tile_test.qml
)
punchi_add_qml_test(
    control_center_application_placeholder_button_test
    control_center_application_placeholder_button_test.qml
)
punchi_add_qml_test(
    control_center_controller_test
    control_center_controller_test.qml
)
punchi_add_qml_test(
    control_center_control_card_test
    control_center_control_card_test.qml
)
punchi_add_qml_test(
    control_center_overlay_layout_test
    control_center_overlay_layout_test.qml
)
punchi_add_qml_test(
    control_center_page_slot_test
    control_center_page_slot_test.qml
)
punchi_add_qml_test(
    control_center_notification_delegate_test
    control_center_notification_delegate_test.qml
)
punchi_add_qml_test(
    control_center_expandable_section_test
    control_center_expandable_section_test.qml
)
punchi_add_qml_test(
    control_center_home_notifications_expansion_test
    control_center_home_notifications_expansion_test.qml
)
punchi_add_qml_test(
    control_center_brightness_role_names_test
    control_center_brightness_role_names_test.qml
)
punchi_add_qml_test(
    control_center_network_page_test
    control_center_network_page_test.qml
)
punchi_add_qml_test(
    control_center_network_submenu_test
    control_center_network_submenu_test.qml
)
punchi_add_qml_test(
    control_center_bluetooth_page_test
    control_center_bluetooth_page_test.qml
)
punchi_add_qml_test(
    control_center_bluetooth_compatibility_test
    control_center_bluetooth_compatibility_test.qml
)
punchi_add_qml_test(
    control_center_audio_page_test
    control_center_audio_page_test.qml
)
# The backend test loads the real plasma-pa models, so the host audio server can
# make pulseaudio-qt warn while it registers the default source. The category is
# silenced in this process only, so failOnWarning() keeps guarding project code
# and the shared QWARN output gate stays meaningful.
punchi_add_qml_test(
    control_center_audio_backend_test
    control_center_audio_backend_test.qml
    "QT_LOGGING_RULES=org.kde.pulseaudio.warning=false"
)
punchi_add_qml_test(
    popup_visible_gap_placement_test
    popup_visible_gap_placement_test.qml
)
punchi_add_qml_test(
    punchimenu_mapped_surface_geometry_test
    punchimenu_mapped_surface_geometry_test.qml
)
punchi_add_qml_test(
    punchimenu_normal_size_state_test
    punchimenu_normal_size_state_test.qml
)
punchi_add_qml_test(
    punchimenu_session_focus_test
    punchimenu_session_focus_test.qml
)
# The offscreen platform cannot create PlasmaQuick window shadows, and the
# launcher tooltip dialog may request one at any point during the gesture. The
# category is silenced in this process only, so failOnWarning() keeps guarding
# project code and the shared QWARN output gate stays meaningful.
punchi_add_qml_test(
    punchimenu_fullscreen_drag_test
    punchimenu_fullscreen_drag_test.qml
    "QT_LOGGING_RULES=kf.plasma.quick.warning=false"
)
# Reorder notices are asserted on headless component instances; the offscreen
# PlasmaQuick surface still requests a window shadow it cannot create.
punchi_add_qml_test(
    punchimenu_reorder_notice_test
    punchimenu_reorder_notice_test.qml
    "QT_LOGGING_RULES=kf.plasma.quick.warning=false"
)
# Guards the proportional page grid from a 1366x768 laptop to 4K and their
# fractional-scaling equivalents, including the 40 px icon floor.
punchi_add_qml_test(
    punchimenu_resolution_matrix_test
    punchimenu_resolution_matrix_test.qml
    "QT_LOGGING_RULES=kf.plasma.quick.warning=false"
)
punchi_add_qml_test(
    folder_popup_motion_test
    folder_popup_motion_test.qml
)
punchi_add_qml_test(
    popup_marquee_label_test
    popup_marquee_label_test.qml
)
punchi_add_qml_test(
    folder_open_location_test
    folder_open_location_test.qml
)
add_test(NAME folder_navigation_grid_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_navigation_test.py
        $<TARGET_FILE:punchi_qmltestrunner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/folder_navigation_grid_test.qml)
set_tests_properties(folder_navigation_grid_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(NAME folder_navigation_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_navigation_test.py
        $<TARGET_FILE:punchi_qmltestrunner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/folder_navigation_test.qml)
set_tests_properties(folder_navigation_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(NAME folder_popup_visible_focus_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_navigation_test.py
        $<TARGET_FILE:punchi_qmltestrunner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/folder_popup_visible_focus_test.qml)
set_tests_properties(folder_popup_visible_focus_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(NAME folder_container_sync_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_navigation_test.py
        $<TARGET_FILE:punchi_qmltestrunner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/folder_container_sync_test.qml)
set_tests_properties(folder_container_sync_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
punchi_add_qml_test(
    folder_fan_view_test
    folder_fan_view_test.qml
)
punchi_add_qml_test(task_popup_surface_test task_popup_surface_test.qml)
add_test(NAME task_scope_config_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/task_scope_config_test.py)
add_executable(task_scope_qml_test_runner task_scope_qml_test_runner.cpp)
target_link_libraries(task_scope_qml_test_runner PRIVATE Qt6::DBus Qt6::Qml Qt6::QuickTest KF6::I18n)
if(TARGET KF6::I18nQml)
    target_link_libraries(task_scope_qml_test_runner PRIVATE KF6::I18nQml)
    target_compile_definitions(task_scope_qml_test_runner PRIVATE PUNCHI_HAS_KLOCALIZED_QML_CONTEXT)
endif()
add_test(NAME task_scope_filters_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        $<TARGET_FILE:task_scope_qml_test_runner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/task_scope_filters_test.qml)
set_tests_properties(task_scope_filters_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
punchi_add_qml_test(
    app_actions_popup_runtime_test
    app_actions_popup_runtime_test.qml
)
punchi_add_qml_test(
    punchimenu_application_state_test
    punchimenu_application_state_test.qml
)
punchi_add_qml_test(
    dynamic_applications_marker_logic_test
    dynamic_applications_marker_logic_test.qml
)
punchi_add_qml_test(
    config_items_default_loading_test
    config_items_default_loading_test.qml
)
add_test(NAME container_native_discovery_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_container_discovery_test.py
        $<TARGET_FILE:punchi_qmltestrunner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/container_native_discovery_test.qml)
set_tests_properties(container_native_discovery_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PYTHONDONTWRITEBYTECODE=1"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(NAME container_load_feedback_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_container_discovery_test.py
        $<TARGET_FILE:config_items_qml_test_runner>
        -import ${CMAKE_BINARY_DIR}/bin
        -input ${CMAKE_CURRENT_SOURCE_DIR}/container_load_feedback_test.qml)
set_tests_properties(container_load_feedback_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PYTHONDONTWRITEBYTECODE=1"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_executable(config_items_qml_test_runner config_items_qml_test_runner.cpp)
target_link_libraries(config_items_qml_test_runner PRIVATE
    Qt6::QuickTest Qt6::Qml Qt6::Quick Qt6::Widgets KF6::I18n)
if(TARGET KF6::I18nQml)
    target_link_libraries(config_items_qml_test_runner PRIVATE KF6::I18nQml)
    target_compile_definitions(config_items_qml_test_runner PRIVATE
        PUNCHI_HAS_KLOCALIZED_QML_CONTEXT=1)
endif()
punchi_add_qml_test(
    config_folder_popups_fan_scroll_test
    config_folder_popups_fan_scroll_test.qml
)
punchi_add_qml_test(
    config_folder_popups_auto_layout_test
    config_folder_popups_auto_layout_test.qml
)
punchi_add_qml_test(
    dynamic_applications_options_test
    dynamic_applications_options_test.qml
)
punchi_add_qml_test(
    container_launcher_drop_logic_test
    container_launcher_drop_logic_test.qml
)
punchi_add_qml_test(
    dock_folder_view_context_test
    dock_folder_view_context_test.qml
)
punchi_add_qml_test(
    folder_fan_visible_rows_test
    folder_fan_visible_rows_test.qml
)
punchi_add_qml_test(
    dock_dynamic_applications_context_test
    dock_dynamic_applications_context_test.qml
)
punchi_add_qml_test(
    task_context_actions_test
    task_context_actions_test.qml
)
punchi_add_qml_test(
    background_quick_actions_test
    background_quick_actions_test.qml
)
punchi_add_qml_test(
    app_actions_popup_navigation_test
    app_actions_popup_navigation_test.qml
)
punchi_add_qml_test(
    dock_context_native_sections_test
    dock_context_native_sections_test.qml
)
punchi_add_qml_test(
    app_actions_popup_sections_test
    app_actions_popup_sections_test.qml
)
add_test(NAME folder_sort_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_folder_sort_test.py
        $<TARGET_FILE:punchi_qmltestrunner> ${CMAKE_BINARY_DIR}/bin)
set_tests_properties(folder_sort_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PYTHONDONTWRITEBYTECODE=1"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
punchi_add_qml_test(
    dynamic_applications_move_geometry_test
    dynamic_applications_move_geometry_test.qml
)
punchi_add_qml_test(
    popup_spacing_metrics_test
    popup_spacing_metrics_test.qml
)
punchi_add_qml_test(
    plasma_panel_sizing_test
    plasma_panel_sizing_test.qml
)
punchi_add_qml_test(
    media_dock_item_morph_test
    media_dock_item_morph_test.qml
)
add_test(NAME media_dock_item_lifecycle_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_container_discovery_test.py
        $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/media_dock_item_lifecycle_test.qml)
set_tests_properties(media_dock_item_lifecycle_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PYTHONDONTWRITEBYTECODE=1"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)

add_executable(media_dock_item_deferred_update_test media_dock_item_deferred_update_test.cpp)
target_compile_definitions(media_dock_item_deferred_update_test PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}")
target_link_libraries(media_dock_item_deferred_update_test PRIVATE
    Qt6::Quick Qt6::Qml Qt6::Test KF6::I18n)
if(TARGET KF6::I18nQml)
    target_link_libraries(media_dock_item_deferred_update_test PRIVATE KF6::I18nQml)
    target_compile_definitions(media_dock_item_deferred_update_test PRIVATE
        PUNCHI_HAS_KLOCALIZED_QML_CONTEXT=1)
endif()
add_test(NAME media_dock_item_deferred_update_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_container_discovery_test.py
        $<TARGET_FILE:media_dock_item_deferred_update_test>)
set_tests_properties(media_dock_item_deferred_update_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PYTHONDONTWRITEBYTECODE=1"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(
    NAME native_popup_spacing_test
    COMMAND ${PUNCHI_DBUS_RUN_SESSION}
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/native_popup_spacing_test.qml
)
set_tests_properties(native_popup_spacing_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PUNCHI_TEST_NATIVE_POPUP=1;LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30
)
add_test(NAME vertical_popup_anchor_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/vertical_popup_anchor_test.qml)
set_tests_properties(vertical_popup_anchor_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};PUNCHI_TEST_NATIVE_POPUP=1;LD_LIBRARY_PATH=${CMAKE_BINARY_DIR}/bin:$ENV{LD_LIBRARY_PATH}"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)

punchi_add_qml_test(
    dock_item_launcher_drop_state_test
    dock_item_launcher_drop_state_test.qml
)
punchi_add_qml_test(
    dock_item_reorder_group_opacity_test
    dock_item_reorder_group_opacity_test.qml
)
punchi_add_qml_test(
    dock_item_tooltip_anchor_test
    dock_item_tooltip_anchor_test.qml
)
add_test(NAME dock_item_click_feedback_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/dock_item_click_feedback_test.qml)
add_test(NAME dock_item_click_instant_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_folder_motion_profile.py 0
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/dock_item_click_feedback_test.qml
        DockItemClickFeedback::test_themeInstantProfile)
set_tests_properties(dock_item_click_feedback_test dock_item_click_instant_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};QT_QUICK_BACKEND=software"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(NAME popup_two_hop_bounce_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/popup_two_hop_bounce_test.qml)
add_test(NAME popup_two_hop_instant_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_folder_motion_profile.py 0
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/popup_two_hop_bounce_test.qml
        PopupTwoHopBounce::test_themeInstantProfile)
set_tests_properties(popup_two_hop_bounce_test popup_two_hop_instant_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};QT_QUICK_BACKEND=software"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(NAME dock_click_collision_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/dock_click_collision_test.qml)
add_test(NAME dock_click_collision_instant_test
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_plasmoid_full_load_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_isolated_qml_tooltip_test.py
        ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/run_folder_motion_profile.py 0
        ${PUNCHI_DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/dbus-session-isolated.conf
        -- $<TARGET_FILE:punchi_qmltestrunner>
        -input ${CMAKE_CURRENT_SOURCE_DIR}/dock_click_collision_test.qml
        DockClickCollision::test_themeInstantProfile)
set_tests_properties(dock_click_collision_test dock_click_collision_instant_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT};QT_QUICK_BACKEND=software"
    FAIL_REGULAR_EXPRESSION "QWARN[ ]*:|TypeError:|ReferenceError:"
    TIMEOUT 30)
add_test(
    NAME item_action_editor_drop_test
    COMMAND ${CMAKE_COMMAND}
        -DTEST_RUNNER=$<TARGET_FILE:punchi_qmltestrunner>
        -DTEST_INPUT=${CMAKE_CURRENT_SOURCE_DIR}/item_action_editor_drop_test.qml
        -P ${CMAKE_CURRENT_SOURCE_DIR}/run_qml_test_with_optional_i18n_warning.cmake
)
set_tests_properties(item_action_editor_drop_test PROPERTIES
    ENVIRONMENT "${PUNCHI_QML_TEST_ENVIRONMENT}"
    TIMEOUT 30
)
punchi_add_qml_test(
    themed_separator_lifecycle_test
    themed_separator_lifecycle_test.qml
)
punchi_add_qml_test(
    separator_appearance_source_test
    separator_appearance_source_test.qml
)

# Tests must not leave Python bytecode caches in the source tree. Applying this
# to every test also covers Python helpers launched indirectly by shell tests.

add_executable(popup_appearance_defaults_test
    popup_appearance_defaults_test.cpp
    ${CMAKE_SOURCE_DIR}/src/popupappearancedefaults.cpp
    ${CMAKE_SOURCE_DIR}/src/popupappearancedefaults.h
)
target_include_directories(popup_appearance_defaults_test PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_compile_definitions(popup_appearance_defaults_test PRIVATE
    PUNCHI_PROJECT_SOURCE_DIR="${CMAKE_SOURCE_DIR}"
)
target_link_libraries(popup_appearance_defaults_test PRIVATE
    Qt6::Gui Qt6::Qml Qt6::Test KF6::ConfigCore KF6::ConfigGui KF6::ConfigQml Plasma::Plasma
)
add_test(NAME popup_appearance_defaults_test COMMAND popup_appearance_defaults_test)
punchi_add_qml_test(dock_note_context_test dock_note_context_test.qml)

get_property(PUNCHI_ALL_TESTS DIRECTORY PROPERTY TESTS)
set_property(TEST ${PUNCHI_ALL_TESTS} APPEND PROPERTY
    ENVIRONMENT "PYTHONDONTWRITEBYTECODE=1"
)
